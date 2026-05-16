import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../../models/apartament_model.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AddApartamentScreen extends StatefulWidget {
  final Apartament? apartament;
  const AddApartamentScreen({super.key, this.apartament});

  @override
  State<AddApartamentScreen> createState() => _AddApartamentScreenState();
}

class _AddApartamentScreenState extends State<AddApartamentScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _guestsController = TextEditingController();
  final _bedroomsController = TextEditingController();
  final _bathroomsController = TextEditingController();
  
  final _latController = TextEditingController();
  final _longController = TextEditingController();
  
  List<String> _selectedAmenities = [];
  final List<String> _availableAmenities = ['Wifi', 'TV', 'Cuina', 'Piscina', 'Aire Condicionat', 'Calefacció', 'Barbacoa', 'Jardí'];
  
  List<XFile> _imageFiles = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.apartament != null) {
      _nameController.text = widget.apartament!.name;
      _descriptionController.text = widget.apartament!.description ?? '';
      _priceController.text = widget.apartament!.pricePerNight.toString();
      _guestsController.text = widget.apartament!.maxGuests.toString();
      _bedroomsController.text = widget.apartament!.bedrooms.toString();
      _bathroomsController.text = widget.apartament!.bathrooms.toString();
      
      _latController.text = widget.apartament!.latitude?.toString() ?? '';
      _longController.text = widget.apartament!.longitude?.toString() ?? '';
      
      _selectedAmenities = List.from(widget.apartament!.amenities);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _guestsController.dispose();
    _bedroomsController.dispose();
    _bathroomsController.dispose();
    _latController.dispose();
    _longController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final List<XFile> selectedImages = await _picker.pickMultiImage();
    if (selectedImages.isNotEmpty) {
      setState(() {
        _imageFiles.addAll(selectedImages);
      });
    }
  }

  Future<String?> _uploadImage(XFile image) async {
    try {
      final uniqueId = DateTime.now().microsecondsSinceEpoch.toString();
      final fileName = 'apt_$uniqueId.jpg';
      final path = 'public/$fileName';
      
      final bytes = await image.readAsBytes();
      
      await Supabase.instance.client.storage
          .from('apartment-images')
          .uploadBinary(path, bytes);
          
      return Supabase.instance.client.storage
          .from('apartment-images')
          .getPublicUrl(path);
    } catch (e) {
      return null;
    }
  }

  Future<void> _saveApartament() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      List<String> imageUrls = widget.apartament?.images != null 
          ? List.from(widget.apartament!.images) 
          : [];

      if (_imageFiles.isNotEmpty) {
        for (XFile image in _imageFiles) {
          final url = await _uploadImage(image);
          if (url != null) imageUrls.add(url);
        }
      }

      final apartamentData = {
        'owner_id': userId,
        'name': _nameController.text,
        'description': _descriptionController.text,
        'price_per_night': double.parse(_priceController.text),
        'max_guests': int.parse(_guestsController.text),
        'bedrooms': int.parse(_bedroomsController.text),
        'bathrooms': int.parse(_bathroomsController.text),
        'amenities': _selectedAmenities,
        'images': imageUrls,
        'latitude': _latController.text.isEmpty ? null : double.parse(_latController.text),
        'longitude': _longController.text.isEmpty ? null : double.parse(_longController.text),
      };

      if (widget.apartament == null) {
        await Supabase.instance.client.from('apartments').insert(apartamentData);
      } else {
        await Supabase.instance.client
            .from('apartments')
            .update(apartamentData)
            .eq('id', widget.apartament!.id);
      }

      if (mounted) {
        context.pop(true); 
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $error')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.apartament == null ? 'Nou Apartament' : 'Editar Apartament')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Imatges de l\'apartament', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  GestureDetector(
                    onTap: _pickImages,
                    child: Container(
                      width: 120,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[400]!),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate, size: 40, color: Colors.grey),
                          SizedBox(height: 4),
                          Text('Afegir', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                  if (widget.apartament != null)
                    ...widget.apartament!.images.map((url) => Container(
                          width: 120,
                          margin: const EdgeInsets.only(right: 12),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
                          child: Image.network(url, fit: BoxFit.cover),
                        )),
                  ..._imageFiles.map((file) => Container(
                        width: 120,
                        margin: const EdgeInsets.only(right: 12),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
                        child: kIsWeb 
                            ? Image.network(file.path, fit: BoxFit.cover) 
                            : Image.file(File(file.path), fit: BoxFit.cover),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 24),

            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Nom de l\'apartament', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Introdueix un nom' : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Descripció', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    decoration: const InputDecoration(labelText: 'Preu / nit (€)', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (v) => (v == null || double.tryParse(v) == null) ? 'Invàlid' : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _guestsController,
                    decoration: const InputDecoration(labelText: 'Max. Hostes', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (v) => (v == null || int.tryParse(v) == null) ? 'Invàlid' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _bedroomsController,
                    decoration: const InputDecoration(labelText: 'Habitacions', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (v) => (v == null || int.tryParse(v) == null) ? 'Invàlid' : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _bathroomsController,
                    decoration: const InputDecoration(labelText: 'Banys', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (v) => (v == null || int.tryParse(v) == null) ? 'Invàlid' : null,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            const Text('Ubicació (Coordenades)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _latController,
                    decoration: const InputDecoration(labelText: 'Latitud (Ex: 39.48)', border: OutlineInputBorder()),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => (v != null && v.isNotEmpty && double.tryParse(v) == null) ? 'Ha de ser un número' : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _longController,
                    decoration: const InputDecoration(labelText: 'Longitud (Ex: -1.10)', border: OutlineInputBorder()),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => (v != null && v.isNotEmpty && double.tryParse(v) == null) ? 'Ha de ser un número' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            const Text('Comoditats (Amenities)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _availableAmenities.map((amenity) {
                return FilterChip(
                  label: Text(amenity),
                  selected: _selectedAmenities.contains(amenity),
                  onSelected: (selected) {
                    setState(() {
                      selected ? _selectedAmenities.add(amenity) : _selectedAmenities.remove(amenity);
                    });
                  },
                );
              }).toList(),
            ),
            
            const SizedBox(height: 32),
            
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: const Color(0xFFE51C4D),
                foregroundColor: Colors.white,
              ),
              onPressed: _isLoading ? null : _saveApartament,
              child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text('Guardar Apartament', style: TextStyle(fontSize: 16)),
            )
          ],
        ),
      ),
    );
  }
}
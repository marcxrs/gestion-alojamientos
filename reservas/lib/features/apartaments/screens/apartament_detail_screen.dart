import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../../models/apartament_model.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class ApartamentDetailScreen extends StatefulWidget {
  final Apartament apartament;

  const ApartamentDetailScreen({super.key, required this.apartament});

  @override
  State<ApartamentDetailScreen> createState() => _ApartamentDetailScreenState();
}

class _ApartamentDetailScreenState extends State<ApartamentDetailScreen> {
  int _currentImageIndex = 0;
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _deleteApartament(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar apartament'),
        content: const Text('Aquesta acció no es pot desfer. Continuar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel·lar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await Supabase.instance.client
            .from('apartments')
            .delete()
            .eq('id', widget.apartament.id);
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Registre eliminat correctament.')),
          );
          context.pop(true); 
        }
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error en l\'eliminació: $error')),
          );
        }
      }
    }
  }

  Future<void> _makeBooking(BuildContext context) async {
    final DateTimeRange? pickedDates = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Selecciona les dates de reserva',
      saveText: 'Continuar',
    );

    if (pickedDates == null) return;

    final int nights = pickedDates.duration.inDays;
    if (nights == 0) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Has de reservar almenys 1 nit.')),
        );
      }
      return;
    }
    
    final double totalPrice = nights * widget.apartament.pricePerNight;

    if (!context.mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Reserva'),
        content: Text(
          'Vols reservar l\'apartament "${widget.apartament.name}"?\n\n'
          'Entrada: ${pickedDates.start.toLocal().toString().split(' ')[0]}\n'
          'Sortida: ${pickedDates.end.toLocal().toString().split(' ')[0]}\n\n'
          'Total: $nights nits x ${widget.apartament.pricePerNight} € = $totalPrice €'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), 
            child: const Text('Cancel·lar')
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text('Confirmar')
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final user = Supabase.instance.client.auth.currentUser;
        
        await Supabase.instance.client.from('bookings').insert({
          'apartment_id': widget.apartament.id,
          'guest_name': user?.email?.split('@')[0] ?? 'Convidat', 
          'guest_email': user?.email ?? 'convidat@email.com',
          'check_in': pickedDates.start.toIso8601String().split('T')[0],
          'check_out': pickedDates.end.toIso8601String().split('T')[0],
          'total_price': totalPrice,
          'status': 'confirmed',
        });
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Reserva realitzada amb èxit! 🎉'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final isOwner = currentUserId == widget.apartament.ownerId;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 350.0,
            floating: false,
            pinned: true,
            actions: [
              if (isOwner)
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Eliminar apartament',
                  onPressed: () => _deleteApartament(context),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax, 
              title: Text(
                widget.apartament.name,
                style: const TextStyle(
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
              background: widget.apartament.images.isEmpty
                  ? Container(color: Colors.grey)
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        PageView.builder(
                          controller: _pageController,
                          onPageChanged: (index) {
                            setState(() {
                              _currentImageIndex = index;
                            });
                          },
                          itemCount: widget.apartament.images.length,
                          itemBuilder: (context, index) {
                            return Image.network(
                              widget.apartament.images[index],
                              fit: BoxFit.cover,
                            );
                          },
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.center,
                              colors: [Colors.black87, Colors.transparent],
                            ),
                          ),
                        ),
                        if (widget.apartament.images.length > 1) ...[
                          Positioned(
                            bottom: 60,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: widget.apartament.images.asMap().entries.map((entry) {
                                return Container(
                                  width: 8.0,
                                  height: 8.0,
                                  margin: const EdgeInsets.symmetric(horizontal: 4.0),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withOpacity(
                                      _currentImageIndex == entry.key ? 0.9 : 0.4,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),

                          Positioned(
                            left: 10,
                            top: 0,
                            bottom: 0,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                icon: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 22),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black.withOpacity(0.3),
                                  shape: const CircleBorder(),
                                  padding: const EdgeInsets.all(4),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () {
                                  if (_currentImageIndex > 0) {
                                    _pageController.previousPage(
                                      duration: const Duration(milliseconds: 300), 
                                      curve: Curves.easeInOut,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                          Positioned(
                            right: 10,
                            top: 0,
                            bottom: 0,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: IconButton(
                                icon: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 22),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black.withOpacity(0.3),
                                  shape: const CircleBorder(),
                                  padding: const EdgeInsets.all(4),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () {
                                  if (_currentImageIndex < widget.apartament.images.length - 1) {
                                    _pageController.nextPage(
                                      duration: const Duration(milliseconds: 300), 
                                      curve: Curves.easeInOut,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${widget.apartament.pricePerNight} € / nit',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const Icon(Icons.star, color: Colors.amber),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (widget.apartament.shortDescription != null) ...[
                      Text(
                        widget.apartament.shortDescription!,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildInfoItem(Icons.people, '${widget.apartament.maxGuests} hostes.'),
                        _buildInfoItem(Icons.bed, '${widget.apartament.bedrooms} hab.'),
                        _buildInfoItem(Icons.bathtub, '${widget.apartament.bathrooms} banys'),
                      ],
                    ),
                    const Divider(height: 32),
                    Text('Descripció', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      widget.apartament.description ?? 'Sense descripció disponible.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    if (widget.apartament.amenities.isNotEmpty) ...[
                      Text('Serveis', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 4.0,
                        children: widget.apartament.amenities.map((amenity) {
                          return Chip(
                            label: Text(amenity),
                            avatar: const Icon(Icons.check, size: 18),
                            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 40), 
                    if (widget.apartament.latitude != null && widget.apartament.longitude != null) ...[
                      Text('Ubicació', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 250,
                        width: double.infinity,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: FlutterMap(
                            options: MapOptions(
                              initialCenter: LatLng(widget.apartament.latitude!, widget.apartament.longitude!),
                              initialZoom: 15.0,
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.example.reservas',
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: LatLng(widget.apartament.latitude!, widget.apartament.longitude!),
                                    width: 40,
                                    height: 40,
                                    child: const Icon(
                                      Icons.location_on,
                                      color: Colors.red,
                                      size: 40,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ]),
          ),
        ],
      ),
      floatingActionButton: isOwner
          ? FloatingActionButton(
              onPressed: () async {
                final result = await context.push('/add-apartament', extra: widget.apartament);
                
                if (result == true) {
                  if (context.mounted) context.pop(true);
                }
              },
              child: const Icon(Icons.edit),
            )
          : null,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              )
            ),
            onPressed: () => _makeBooking(context),
            child: const Text('Reservar Ara', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Column(
      children: [
        Icon(icon, color: Colors.grey[600]),
        const SizedBox(height: 4),
        Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
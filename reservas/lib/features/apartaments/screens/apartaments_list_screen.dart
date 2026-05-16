import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../models/apartament_model.dart';

class ApartamentsListScreen extends StatefulWidget {
  const ApartamentsListScreen({super.key});

  @override
  State<ApartamentsListScreen> createState() => _ApartamentsListScreenState();
}

class _ApartamentsListScreenState extends State<ApartamentsListScreen> {
  late Future<List<Apartament>> _apartamentsFuture;

  @override
  void initState() {
    super.initState();
    _loadApartaments();
  }

  Future<void> _loadApartaments() async {
    setState(() {
      _apartamentsFuture = Supabase.instance.client
          .from('apartments')
          .select()
          .order('created_at', ascending: false)
          .withConverter(
            (data) => data.map((json) => Apartament.fromJson(json)).toList(),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Apartaments'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Tancar sessió',
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) context.go('/login');
            },
          )
        ],
      ),
      body: FutureBuilder<List<Apartament>>(
        future: _apartamentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return RefreshIndicator(
              onRefresh: _loadApartaments,
              child: ListView(
                children: const [
                  SizedBox(height: 300),
                  Center(child: Text('No hi ha apartaments disponibles.')),
                ],
              ),
            );
          }

          final apartaments = snapshot.data!;

          return RefreshIndicator(
            onRefresh: _loadApartaments,
            child: ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: apartaments.length,
              itemBuilder: (context, index) {
                final apt = apartaments[index];
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  clipBehavior: Clip.antiAlias,
                  color: Colors.white,
                  child: InkWell(
                    onTap: () async { 
                      final result = await context.push('/apartament-detail', extra: apt);
                      
                      if (result == true) {
                        _loadApartaments();
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            if (apt.images.isNotEmpty)
                              Image.network(
                                apt.images.first,
                                height: 200,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              )
                            else
                              Container(height: 200, color: Colors.grey[300]),
                            Positioned(
                              bottom: 12,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${apt.pricePerNight}€ / nit',
                                  style: const TextStyle(
                                    color: Color(0xFFE51C4D),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                apt.name,
                                style: Theme.of(context).textTheme.titleLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                apt.shortDescription ?? 'Allotjament exclusiu a Utiel-Requena.',
                                style: Theme.of(context).textTheme.bodySmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 16),
                              
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildWebIconInfo(Icons.people_outline, '${apt.maxGuests} Huéspedes'),
                                  _buildWebIconInfo(Icons.bed_outlined, '${apt.bedrooms} Hab.'),
                                  _buildWebIconInfo(Icons.bathtub_outlined, '${apt.bathrooms} Baño'),
                                ],
                              ),
                              const SizedBox(height: 16),
                              
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF131A2A),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                  onPressed: () {
                                    context.push('/apartament-detail', extra: apt);
                                  },
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('Ver disponibilidad', style: TextStyle(fontSize: 16)),
                                      SizedBox(width: 8),
                                      Icon(Icons.arrow_forward, size: 18),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await context.push('/add-apartament');
          if (result == true) {
            _loadApartaments();
          }
        },
        tooltip: 'Nou apartament',
        child: const Icon(Icons.add),
      ),
    );
  }
  
  Widget _buildWebIconInfo(IconData icon, String label) {
  return Row(
    children: [
      Icon(icon, size: 18, color: const Color(0xFFE51C4D)),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
    ],
  );
}
}
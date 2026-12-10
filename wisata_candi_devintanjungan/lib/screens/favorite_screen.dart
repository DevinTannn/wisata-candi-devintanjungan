import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wisata_candi_devintanjungan/data/candi_data.dart';
import 'package:wisata_candi_devintanjungan/models/candi.dart';
import 'package:wisata_candi_devintanjungan/screens/detail_screen.dart';

class FavoriteScreen extends StatefulWidget {
  const FavoriteScreen({super.key});

  @override
  State<FavoriteScreen> createState() => _FavoriteScreenState();
}

class _FavoriteScreenState extends State<FavoriteScreen> {
  List<Candi> _favoriteCandiList = [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<Candi> favorites = [];

    for (final Candi candi in candiList) {
      final bool isFavorite = prefs.getBool('favorite_${candi.name}') ?? false;
      if (isFavorite) {
        favorites.add(candi);
      }
    }

    if (!mounted) return;
    setState(() {
      _favoriteCandiList = favorites;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorite'),
      ),
      body: _favoriteCandiList.isEmpty
          ? const Center(
        child: Text('Belum ada candi favorit'),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _favoriteCandiList.length,
        itemBuilder: (context, index) {
          final Candi candi = _favoriteCandiList[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Hero(
                tag: candi.imageAsset,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    candi.imageAsset,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 64,
                        height: 64,
                        color: Colors.deepPurple[100],
                        child: const Icon(Icons.image_not_supported),
                      );
                    },
                  ),
                ),
              ),
              title: Text(candi.name),
              subtitle: Text(candi.location),
              trailing: const Icon(Icons.favorite, color: Colors.red),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DetailScreen(candi: candi),
                  ),
                ).then((_) => _loadFavorites());
              },
            ),
          );
        },
      ),
    );
  }
}
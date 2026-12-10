import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:wisata_candi_devintanjungan/data/candi_data.dart';
import 'package:wisata_candi_devintanjungan/models/candi.dart';
import 'package:wisata_candi_devintanjungan/widgets/profile_info_item.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // TODO: 1. Deklarasikan variabel yang dibutuhkan
  bool isSignedIn = false;
  String fullName = '';
  String userName = '';
  int favoriteCandiCount = 0;

  // Variabel untuk integrasi kamera dan galeri (PPT Integrasi Kamera dan Gambar)
  String _imageFile = '';
  Uint8List? _webImageBytes;
  final ImagePicker picker = ImagePicker();

  final TextEditingController _fullNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // Memuat dan mendekripsi data pengguna, jumlah favorit, serta path foto profil dari SharedPreferences
  Future<void> _loadUserData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final bool signedIn = prefs.getBool('isSignedIn') ?? false;
    final String encryptedFullName = prefs.getString('fullname') ?? '';
    final String encryptedUsername = prefs.getString('username') ?? '';
    final String keyString = prefs.getString('key') ?? '';
    final String ivString = prefs.getString('iv') ?? '';
    final String savedImagePath = prefs.getString('profile_image_path') ?? '';

    String decryptedFullName = '';
    String decryptedUsername = '';

    try {
      if (keyString.isNotEmpty && ivString.isNotEmpty) {
        final encrypt.Key key = encrypt.Key.fromBase64(keyString);
        final iv = encrypt.IV.fromBase64(ivString);
        final encrypter = encrypt.Encrypter(encrypt.AES(key));

        if (encryptedFullName.isNotEmpty) {
          decryptedFullName = encrypter.decrypt64(encryptedFullName, iv: iv);
        }
        if (encryptedUsername.isNotEmpty) {
          decryptedUsername = encrypter.decrypt64(encryptedUsername, iv: iv);
        }
      }
    } catch (e) {
      debugPrint('Error decrypting profile data: $e');
    }

    int favCount = 0;
    for (final Candi candi in candiList) {
      final bool isFav = prefs.getBool('favorite_${candi.name}') ?? false;
      if (isFav) {
        favCount++;
      }
    }

    if (!mounted) return;
    setState(() {
      isSignedIn = signedIn;
      fullName = decryptedFullName;
      userName = decryptedUsername;
      favoriteCandiCount = favCount;
      _imageFile = savedImagePath;
    });
  }

  // Metode _getImage untuk mengambil gambar dari sumber yang dipilih dan menyimpan path ke SharedPreferences
  Future<void> _getImage(ImageSource source) async {
    final XFile? pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_image_path', pickedFile.path);

      if (kIsWeb) {
        final Uint8List bytes = await pickedFile.readAsBytes();
        if (!mounted) return;
        setState(() {
          _imageFile = pickedFile.path;
          _webImageBytes = bytes;
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _imageFile = pickedFile.path;
      });
    }
  }

  // Metode _showPicker untuk menampilkan Modal Bottom Sheet pilihan Gallery dan Camera
  void _showPicker() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Image Source',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.of(context).pop();
                _getImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Camera'),
              onTap: () {
                Navigator.of(context).pop();
                _getImage(ImageSource.camera);
              },
            ),
          ],
        );
      },
    );
  }

  // TODO: 5. Implementasi fungsi signIn
  void signIn() {
    Navigator.pushNamed(context, '/signin').then((_) {
      _loadUserData();
    });
  }

  // TODO: 6. Implementasi fungsi signOut
  Future<void> signOut() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isSignedIn', false);
    await prefs.setString('fullname', '');
    await prefs.setString('username', '');
    await prefs.setString('password', '');
    await prefs.setString('profile_image_path', '');

    if (!mounted) return;
    setState(() {
      isSignedIn = false;
      fullName = '';
      userName = '';
      _imageFile = '';
      _webImageBytes = null;
    });
  }

  // Memperbarui dan mengenkripsi nama lengkap baru ke SharedPreferences
  Future<void> editFullName(String newFullName) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String trimmedName = newFullName.trim();
    if (trimmedName.isEmpty) return;

    String keyString = prefs.getString('key') ?? '';
    String ivString = prefs.getString('iv') ?? '';

    encrypt.Key key;
    encrypt.IV iv;

    if (keyString.isNotEmpty && ivString.isNotEmpty) {
      key = encrypt.Key.fromBase64(keyString);
      iv = encrypt.IV.fromBase64(ivString);
    } else {
      key = encrypt.Key.fromLength(32);
      iv = encrypt.IV.fromLength(16);
      await prefs.setString('key', key.base64);
      await prefs.setString('iv', iv.base64);
    }

    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    final encryptedName = encrypter.encrypt(trimmedName, iv: iv);

    await prefs.setString('fullname', encryptedName.base64);

    if (!mounted) return;
    setState(() {
      fullName = trimmedName;
    });
  }

  void _showEditFullNameDialog() {
    _fullNameController.text = fullName;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Ubah Nama'),
          content: TextField(
            controller: _fullNameController,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final String updatedName = _fullNameController.text;
                Navigator.pop(context);
                await editFullName(updatedName);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasValidFile =
        !kIsWeb && _imageFile.isNotEmpty && File(_imageFile).existsSync();

    return Scaffold(
      body: Stack(
        children: [
          // Background Header
          Container(
            height: 200,
            width: double.infinity,
            color: Colors.deepPurple,
          ),

          // Konten Utama
          SingleChildScrollView(
            child: Column(
              children: [
                // TODO: 2. Buat ProfileHeader (foto profil)
                Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 130),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.deepPurple,
                              width: 2,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: SizedBox(
                              width: 100,
                              height: 100,
                              // Tampilkan gambar dari bytes (Web), file (Mobile), atau fallback placeholder aset / ikon person
                              child: kIsWeb && _webImageBytes != null
                                  ? Image.memory(
                                _webImageBytes!,
                                fit: BoxFit.cover,
                              )
                                  : hasValidFile
                                  ? Image.file(
                                File(_imageFile),
                                fit: BoxFit.cover,
                              )
                                  : Image.asset(
                                'images/placeholder_image.png',
                                fit: BoxFit.cover,
                                errorBuilder:
                                    (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.deepPurple[100],
                                    child: const Icon(
                                      Icons.person,
                                      size: 50,
                                      color: Colors.deepPurple,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        if (isSignedIn)
                        // Memicu _showPicker saat tombol kamera dengan border hitam ditekan
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.black,
                                width: 1.5,
                              ),
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: _showPicker,
                              icon: const Icon(
                                Icons.camera_alt,
                                size: 18,
                                color: Colors.black,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // TODO: 3. Buat ProfileInfo (info pengguna)
                ProfileInfoItem(
                  icon: Icons.lock,
                  label: 'Pengguna',
                  value: userName,
                  iconColor: Colors.amber,
                ),
                const SizedBox(height: 4),
                Divider(color: Colors.deepPurple[100]),
                const SizedBox(height: 10),

                ProfileInfoItem(
                  icon: Icons.person,
                  label: 'Nama',
                  value: fullName,
                  showEditIcon: isSignedIn,
                  onEditPressed: _showEditFullNameDialog,
                  iconColor: Colors.blue,
                ),
                const SizedBox(height: 4),
                Divider(color: Colors.deepPurple[100]),
                const SizedBox(height: 10),

                ProfileInfoItem(
                  icon: Icons.favorite,
                  label: 'Favorit',
                  value: favoriteCandiCount > 0 ? '$favoriteCandiCount' : '0',
                  iconColor: Colors.red,
                ),

                // TODO: 4. Buat ProfileActions (tombol sign in/out)
                const SizedBox(height: 4),
                Divider(color: Colors.deepPurple[100]),
                const SizedBox(height: 20),

                isSignedIn
                    ? ElevatedButton(
                  onPressed: signOut,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                  ),
                  child: const Text('Sign Out'),
                )
                    : ElevatedButton(
                  onPressed: signIn,
                  child: const Text('Sign In'),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
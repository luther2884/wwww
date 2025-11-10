import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ecommerce_app/screens/admin_order_screen.dart';
import 'package:ecommerce_app/screens/admin_chat_list_screen.dart';
import 'package:ecommerce_app/widgets/image_widget.dart';
import 'dart:ui' as ui;

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _imageUrlController = TextEditingController();
  bool _isLoading = false;
  XFile? _selectedImage;
  String? _selectedImageDataUrl;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 40,
        maxWidth: 800,
        maxHeight: 800,
      );
      if (image != null) {
        final compressedBytes = await _compressImage(image);
        if (compressedBytes != null) {
          final base64Image = base64Encode(compressedBytes);
          final String dataUrl = 'data:image/jpeg;base64,$base64Image';
          
          // Firestore limit
          if (compressedBytes.length > 900000) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Image is still too large. Please use a smaller image or enter an image URL instead.'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
            return;
          }
          
          setState(() {
            _selectedImage = image;
            _selectedImageDataUrl = dataUrl;
            _imageUrlController.clear();
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  Future<Uint8List?> _compressImage(XFile image) async {
    try {
      final bytes = await image.readAsBytes();
      

      if (bytes.length < 900000) {
        return bytes;
      }
      

      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 800,
        targetHeight: 800,
      );
      final frame = await codec.getNextFrame();
      
      // Convert to PNG format
      final byteData = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return bytes;
      
      final compressedBytes = byteData.buffer.asUint8List();
      
      // If still too large, return original bytes
      if (compressedBytes.length > 900000) {
        return bytes;
      }
      
      return compressedBytes;
    } catch (e) {
      // If compression fails, return original bytes
      return await image.readAsBytes();
    }
  }

  Future<String?> _convertImageToDataUrl() async {
    if (_selectedImage == null) return null;

    try {
      // Use compressed bytes if available, otherwise compress now
      Uint8List? bytes;
      if (_selectedImageDataUrl != null) {
        // Extract bytes from existing data URL
        final base64String = _selectedImageDataUrl!.split(',').last;
        bytes = base64Decode(base64String);
      } else {
        bytes = await _compressImage(_selectedImage!);
      }
      
      if (bytes == null) return null;
      
      // Check size limit
      if (bytes.length > 900000) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image is too large. Please use a smaller image or enter an image URL instead.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return null;
      }
      
      final base64Image = base64Encode(bytes);
      final String dataUrl = 'data:image/jpeg;base64,$base64Image';
      return dataUrl;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error converting image: $e')),
        );
      }
      return null;
    }
  }

  Future<void> _uploadProduct() async {
    if (!_formKey.currentState!.validate()) return;
    
    String? imageUrl;
    
    if (_selectedImage != null) {
      imageUrl = await _convertImageToDataUrl();
      if (imageUrl == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to convert image. Please try again.')),
          );
        }
        return;
      }
    } else {
      imageUrl = _imageUrlController.text.trim();
      if (imageUrl.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select an image or enter an image URL.')),
          );
        }
        return;
      }
    }

    setState(() => _isLoading = true);
    try {
      await _firestore.collection('products').add({
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.tryParse(_priceController.text.trim()) ?? 0.0,
        'imageUrl': imageUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product uploaded successfully!')),
        );
      }
      _formKey.currentState!.reset();
      _nameController.clear();
      _descriptionController.clear();
      _priceController.clear();
      _imageUrlController.clear();
      setState(() {
        _selectedImage = null;
        _selectedImageDataUrl = null;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload product: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.list_alt),
                label: const Text('Manage All Orders'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA36B3F),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 16),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AdminOrderScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('View User Chats'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA36B3F),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 16),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AdminChatListScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 30, thickness: 1),
              const Text(
                'Add New Product',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _imageUrlController,
                        decoration: const InputDecoration(
                          labelText: 'Image URL (or upload from device)',
                          hintText: 'Enter URL or click button to upload',
                        ),
                        keyboardType: TextInputType.url,
                        enabled: _selectedImage == null,
                        validator: (value) {
                          if (_selectedImage == null) {
                            if (value == null || value.isEmpty) {
                              return 'Please select an image or enter URL';
                            }
                            if (!value.startsWith('http')) {
                              return 'Please enter a valid URL (e.g., http://...)';
                            }
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Upload'),
                      onPressed: _pickImage,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                    ),
                  ],
                ),
                if (_selectedImage != null && _selectedImageDataUrl != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ImageWidget(
                        imageUrl: _selectedImageDataUrl!,
                        fit: BoxFit.cover,
                        height: 200,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.delete),
                        label: const Text('Remove Image'),
                        onPressed: () {
                          setState(() {
                            _selectedImage = null;
                            _selectedImageDataUrl = null;
                          });
                        },
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Product Name'),
                  validator: (value) => value!.isEmpty ? 'Please enter a name' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                  validator: (value) => value!.isEmpty ? 'Please enter a description' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(labelText: 'Price'),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter a price';
                    if (double.tryParse(value) == null) return 'Please enter a valid number';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: _isLoading ? null : _uploadProduct,
                  child: _isLoading ? const CircularProgressIndicator() : const Text('Upload Product'),
                ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}



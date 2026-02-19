import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'cart_page.dart';
import '../theme_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:collection/collection.dart';
import '../services/cart_service.dart';
import '../services/favorite_service.dart';
import '../services/cache_service.dart';

class ProductDetailScreen extends StatefulWidget {
  final int productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Map<String, dynamic>? product;
  bool isLoading = true;

  String selectedSize = 'M';
  String selectedTemperature = 'S';

  bool showToppings = false;
  int? selectedToppingIndex;

  double _dragPosition = 0.0;
  bool _checkoutVisible = false;

  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _isGif = false; // Indique si on affiche un GIF au lieu d'une vidéo
  String? _gifNetworkUrl; // URL du GIF réseau

  final Map<int, Set<int>> _selectedComplementaryIndices = {};
  bool isFavorite = false;

  int totalEnergy = 0;
  int totalProtein = 0;
  int totalCarbs = 0;
  int totalFat = 0;
  double totalPrice = 0.0;

  // FONCTION SÉCURISÉE POUR ÉVITER LES CRASH DE CAST
  List<dynamic> _safeList(String key) {
    final value = product?[key];
    return value is List ? value : <dynamic>[];
  }

  @override
  void initState() {
    super.initState();
    _loadFromCacheFirst();
    _loadFavoriteStatus();
  }

  // Charger depuis le cache d'abord pour éviter le loader
  Future<void> _loadFromCacheFirst() async {
    final cachedProduct = await CacheService.getProduct(widget.productId);
    if (cachedProduct != null && mounted) {
      setState(() {
        product = cachedProduct;
        isLoading = false;

        // Sécurisation température
        final temps = _safeList('temperature');
        if (temps.isNotEmpty && !temps.contains(selectedTemperature)) {
          selectedTemperature = temps[0].toString();
        }
      });

      _initializeVideo();
      _initializeDefaultSelections();
      _initializeDefaultSize();
      _updateTotalNutrition();
      _updateTotalPrice();
    }
    
    // Ensuite, charger depuis l'API pour mettre à jour
    _fetchProduct();
  }

  void _toggleFavorite() async {
    if (product == null) return;
    final id = product!['id'];
    if (id == null) return;
    final int productId = id is int ? id : int.tryParse(id.toString()) ?? 0;
    if (productId == 0) return;

    if (isFavorite) {
      await FavoriteService.removeFavorite(productId);
    } else {
      final price = (product!['salePrice'] as num?)?.toDouble() ?? 0.0;
      await FavoriteService.addFavorite(
        FavoriteProduct(
          id: productId,
          name: product!['name']?.toString() ?? 'Product',
          price: price,
          image: product!['img']?.toString(),
        ),
      );
    }
    if (!mounted) return;
    setState(() => isFavorite = !isFavorite);
  }

  Widget _circleFavoriteButton() {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: _toggleFavorite,
      child: Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(
          color: theme.cardColor,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 3)],
        ),
        child: Center(
          child: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            color: isFavorite ? Colors.red : theme.iconTheme.color,
            size: 20,
          ),
        ),
      ),
    );
  }

  Future<void> _loadFavoriteStatus() async {
    final favorites = await FavoriteService.getFavorites();
    if (!mounted) return;
    setState(() {
      isFavorite = favorites.any((item) => item.id == widget.productId);
    });
  }

  // CORRIGÉ : Gestion propre du format API (objet ou liste)
  Future<void> _fetchProduct() async {
    // Ne charger depuis l'API que pour mettre à jour (le cache a déjà été chargé si disponible)
    try {
      final response = await http.get(
        Uri.parse('https://www.9m2.coffee/get-product/${widget.productId}'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        Map<String, dynamic> productData;
        if (data is List) {
          if (data.isEmpty) {
            if (mounted && product == null) {
              setState(() => isLoading = false);
            }
            return;
          }
          productData = data[0] as Map<String, dynamic>;
        } else if (data is Map<String, dynamic>) {
          productData = data;
        } else {
          if (mounted && product == null) {
            setState(() => isLoading = false);
          }
          return;
        }

        // Sauvegarder dans le cache
        await CacheService.setProduct(widget.productId, productData);

        if (mounted) {
          setState(() {
            product = productData;
            isLoading = false;

            // Sécurisation température
            final temps = _safeList('temperature');
            if (temps.isNotEmpty && !temps.contains(selectedTemperature)) {
              selectedTemperature = temps[0].toString();
            }
          });

          _initializeVideo();
          _initializeDefaultSelections();
          _initializeDefaultSize();
          _updateTotalNutrition();
          _updateTotalPrice();
        }
      } else {
        if (mounted && product == null) {
          setState(() => isLoading = false);
        }
      }
    } catch (e) {
      print('Erreur API produit: $e');
      if (mounted && product == null) {
        setState(() => isLoading = false);
      }
    }
  }

  void _initializeDefaultSize() {
    if (product == null) return;
    final sizes = _safeList('sizes');
    if (sizes.length == 1) {
      setState(() {
        selectedSize = sizes[0].toString();
      });
    }
  }

  void _initializeDefaultSelections() {
    if (product == null) return;
    final categories = _safeList('productComplementaryCategory');
    final items = _safeList('productComplementary');

    for (int catIndex = 0; catIndex < categories.length; catIndex++) {
      final cat = categories[catIndex];
      final bool required = cat['required'] == true;
      if (!required) continue;

      final catId = cat['id'];
      final filteredItems = items
          .where((item) => item['productComplementaryCategoriesId'] == catId)
          .toList();

      int? defaultIndex;
      for (int i = 0; i < filteredItems.length; i++) {
        if (filteredItems[i]['default'] == true) {
          defaultIndex = i;
          break;
        }
      }
      defaultIndex ??= filteredItems.isNotEmpty ? 0 : null;

      if (defaultIndex != null) {
        _selectedComplementaryIndices.putIfAbsent(catIndex, () => <int>{});
        _selectedComplementaryIndices[catIndex]!.add(defaultIndex);
      }
    }
  }

  void _initializeVideo() {
    // Nettoyer l'ancien contrôleur s'il existe
    _videoController?.dispose();
    _videoController = null;
    _isVideoInitialized = false;
    _isGif = false;
    _gifNetworkUrl = null;
    
    if (product == null) return;
    final videoPath = product!['video'] as String?;
    if (videoPath != null && videoPath.isNotEmpty) {
      final url = 'https://www.9m2.coffee/get-public-image-server/$videoPath';
      
      // Vérifier si c'est un GIF (extension .gif)
      final lowerFileName = videoPath.toLowerCase();
      if (lowerFileName.endsWith('.gif')) {
        _isGif = true;
        _gifNetworkUrl = url;
        if (mounted) {
          setState(() {});
        }
      } else {
        // C'est une vraie vidéo
        _videoController = VideoPlayerController.network(url)
          ..initialize().then((_) {
            if (mounted && _videoController != null) {
              setState(() {
                _isVideoInitialized = true;
                _videoController!.setVolume(0);
                _videoController!.setLooping(true);
                _videoController!.play();
              });
            }
          }).catchError((e) {
            print("Erreur vidéo: $e");
            // Si la vidéo échoue, essayer comme GIF
            _isGif = true;
            _gifNetworkUrl = url;
            if (mounted) {
              setState(() {
                _isVideoInitialized = false;
              });
            }
          });
      }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  void _updateTotalNutrition() {
    if (product == null) return;
    final baseEnergy = product!['energy'] as int? ?? 0;
    final baseProtein = product!['protein'] as int? ?? 0;
    final baseCarbs = product!['carbs'] as int? ?? 0;
    final baseFat = product!['fet'] as int? ?? 0;

    int addedEnergy = 0, addedProtein = 0, addedCarbs = 0, addedFat = 0;
    final items = _safeList('productComplementary');

    _selectedComplementaryIndices.forEach((catIndex, selectedIndices) {
      final catId = _safeList('productComplementaryCategory').isNotEmpty
          ? _safeList('productComplementaryCategory')[catIndex]['id']
          : null;
      if (catId == null) return;

      final filteredItems = items
          .where((item) => item['productComplementaryCategoriesId'] == catId)
          .toList();

      for (int index in selectedIndices) {
        if (index < filteredItems.length) {
          final item = filteredItems[index];
          addedEnergy += item['energy'] as int? ?? 0;
          addedProtein += item['protein'] as int? ?? 0;
          addedCarbs += item['carbs'] as int? ?? 0;
          addedFat += item['fet'] as int? ?? 0;
        }
      }
    });

    totalEnergy = baseEnergy + addedEnergy;
    totalProtein = baseProtein + addedProtein;
    totalCarbs = baseCarbs + addedCarbs;
    totalFat = baseFat + addedFat;
  }

  void _updateTotalPrice() {
    if (product == null) return;
    final basePrice = (product!['salePrice'] as num?)?.toDouble() ?? 0.0;
    double addedPrice = 0.0;
    final items = _safeList('productComplementary');

    _selectedComplementaryIndices.forEach((catIndex, selectedIndices) {
      final catId = _safeList('productComplementaryCategory').length > catIndex
          ? _safeList('productComplementaryCategory')[catIndex]['id']
          : null;
      if (catId == null) return;

      final filteredItems = items
          .where((item) => item['productComplementaryCategoriesId'] == catId)
          .toList();

      for (int index in selectedIndices) {
        if (index < filteredItems.length) {
          final item = filteredItems[index];
          if (item['pricingType'] == 'paid') {
            addedPrice += (item['price'] as num?)?.toDouble() ?? 0.0;
          }
        }
      }
    });

    totalPrice = basePrice + addedPrice;
  }

  Widget _buildMediaWidget({Key? key}) {
    final theme = Theme.of(context);
    if (isLoading) {
      return Container(
        key: key,
        color: theme.scaffoldBackgroundColor.withOpacity(0.3),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    if (product == null) {
      return Container(
        key: key,
        color: theme.scaffoldBackgroundColor.withOpacity(0.3),
        child: const Center(child: Text("Produit non trouvé")),
      );
    }

    final img = product!['img'] as String?;
    final video = product!['video'] as String?;

    // Si une vidéo existe, vérifier si c'est un GIF ou une vraie vidéo
    if (video != null && video.isNotEmpty) {
      // Si c'est un GIF, l'afficher avec Image.network
      if (_isGif && _gifNetworkUrl != null) {
        return Image.network(
          _gifNetworkUrl!,
          key: key,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/iced_coffee.png',
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
          ),
        );
      }
      
      // Si c'est une vraie vidéo, afficher la vidéo directement (ou loader pendant initialisation)
      if (_videoController != null && _isVideoInitialized && _videoController!.value.isInitialized) {
        final videoSize = _videoController!.value.size;
        if (videoSize.width > 0 && videoSize.height > 0) {
          return Container(
            key: key,
            width: double.infinity,
            height: double.infinity,
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: videoSize.width,
                height: videoSize.height,
                child: VideoPlayer(_videoController!),
              ),
            ),
          );
        }
      }
      // Afficher un loader pendant l'initialisation de la vidéo ou si erreur
      return Container(
        key: key,
        width: double.infinity,
        height: double.infinity,
        color: theme.scaffoldBackgroundColor.withOpacity(0.3),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    
    // Si pas de vidéo, afficher l'image qui occupe tout l'espace
    if (img != null && img.isNotEmpty) {
      return Image.network(
        'https://www.9m2.coffee/get-public-image-server/$img',
        key: key,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          'assets/iced_coffee.png',
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }
    return Container(key: key, color: theme.scaffoldBackgroundColor.withOpacity(0.3));
  }

  Widget _circleImageButton(String assetPath, VoidCallback onTap, {double size = 18}) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(
          color: theme.cardColor,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 3)],
        ),
        child: Center(
          child: Image.asset(assetPath, width: size, height: size, color: theme.textTheme.bodyLarge?.color),
        ),
      ),
    );
  }

  Widget _buildCupSizeSelector() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey.shade300;

    final sizes = _safeList('sizes');
    if (sizes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Cup size", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor)),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: sizes.map((size) {
            final isSelected = size.toString() == selectedSize;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: GestureDetector(
                  onTap: () => setState(() => selectedSize = size.toString()),
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: isSelected ? primary.withOpacity(0.1) : theme.cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isSelected ? primary : borderColor, width: 1.2),
                    ),
                    child: Center(
                      child: Text(
                        size.toString(),
                        style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: isSelected ? primary : textColor),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTemperatureSelector() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey.shade300;

    final temperatures = _safeList('temperature');
    if (temperatures.isEmpty) return const SizedBox.shrink();

    final tempLabels = {'C': 'C', 'S': 'S', 'H': 'H'};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Temperature", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor)),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: temperatures.map((temp) {
            final isSelected = temp == selectedTemperature;
            final label = tempLabels[temp] ?? temp;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: GestureDetector(
                  onTap: () => setState(() => selectedTemperature = temp),
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: isSelected ? primary.withOpacity(0.1) : theme.cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isSelected ? primary : borderColor, width: 1.2),
                    ),
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: isSelected ? primary : textColor),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildNutritionSection() {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color;
    final borderColor = theme.brightness == Brightness.dark ? Colors.grey.shade700 : Colors.grey.shade300;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor, width: 1),
        borderRadius: BorderRadius.circular(16),
        color: theme.cardColor,
      ),
      child: Column(
        children: [
          Text("Nutrition", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: textColor)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NutritionItem(label: 'Protein', value: '${totalProtein}g'),
              _NutritionItem(label: 'Calories', value: '${totalEnergy}kcal'),
              _NutritionItem(label: 'Fats', value: '${totalFat}g'),
              _NutritionItem(label: 'Carbs', value: '${totalCarbs}g'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection() {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color;
    final borderColor = theme.brightness == Brightness.dark ? Colors.grey.shade700 : Colors.grey.shade300;
    final description = product?['description'] as String? ?? "No description available.";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor, width: 1),
        borderRadius: BorderRadius.circular(16),
        color: theme.cardColor,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Description", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: textColor)),
          const SizedBox(height: 10),
          Text(description, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: textColor?.withOpacity(0.8), height: 1.5)),
        ],
      ),
    );
  }

  String _generateCartItemId() {
    if (product == null) return '';
    final productId = product!['id']?.toString() ?? '';
    final complementaryKey = _selectedComplementaryIndices.entries
        .map((e) => '${e.key}:${e.value.toList()..sort()}')
        .toList()..sort();
    return '$productId-${selectedSize}-${selectedTemperature}-${complementaryKey.join(',')}';
  }

  Map<int, List<Map<String, dynamic>>> _buildSelectedComplementaries() {
    final Map<int, List<Map<String, dynamic>>> selections = {};
    if (product == null) return selections;

    final categories = _safeList('productComplementaryCategory');
    final items = _safeList('productComplementary');

    _selectedComplementaryIndices.forEach((catIndex, selectedIndices) {
      if (catIndex >= categories.length) return;
      final category = categories[catIndex];
      final catIdRaw = category['id'];
      final int? catId = catIdRaw is int ? catIdRaw : int.tryParse(catIdRaw?.toString() ?? '');
      if (catId == null) return;

      final filteredItems = items.where((item) => item['productComplementaryCategoriesId'] == catId).toList();
      final List<Map<String, dynamic>> selectedList = [];

      for (final index in selectedIndices) {
        if (index >= filteredItems.length) continue;
        final item = filteredItems[index];
        final compIdRaw = item['id'];
        final int? compId = compIdRaw is int ? compIdRaw : int.tryParse(compIdRaw?.toString() ?? '');
        final double price = item['pricingType'] == 'paid' ? ((item['price'] as num?)?.toDouble() ?? 0.0) : 0.0;
        selectedList.add({
          'id': compId ?? 0,
          'name': item['complementaryName'] ?? '',
          'price': price,
          'quantity': 1,
        });
      }
      if (selectedList.isNotEmpty) selections[catId] = selectedList;
    });

    return selections;
  }

  Future<void> _addToCart() async {
    if (product == null) return;
    final id = product!['id'] is int ? product!['id'] : int.tryParse(product!['id'].toString()) ?? 0;
    if (id == 0) return;

    final cartItemId = _generateCartItemId();
    final complementarySelections = _buildSelectedComplementaries();

    final cartItem = CartItem(
      id: cartItemId,
      productId: id,
      name: product!['name']?.toString() ?? 'Product',
      image: product!['img']?.toString(),
      size: selectedSize,
      temperature: selectedTemperature,
      price: totalPrice,
      quantity: 1,
      complementarySelections: complementarySelections,
    );

    await CartService.addToCart(cartItem);
  }

  Widget _buildSwipeButton() {
    final theme = Theme.of(context);
    double maxDrag = 200;
    double opacity = 1.0 - (_dragPosition / maxDrag).clamp(0.0, 1.0);
    final priceText = '${totalPrice.toStringAsFixed(2)} QR';

    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        if (_checkoutVisible) return;
        setState(() {
          _dragPosition = (_dragPosition + details.delta.dx).clamp(0.0, maxDrag);
        });
      },
      onHorizontalDragEnd: (details) async {
        if (_checkoutVisible) return;
        if (_dragPosition > maxDrag * 0.9) {
          await _addToCart();
          setState(() {
            _checkoutVisible = true;
            _dragPosition = maxDrag;
          });
        } else {
          setState(() {
            _checkoutVisible = false;
            _dragPosition = 0.0;
          });
        }
      },
      onTap: () => _checkoutVisible ? Navigator.push(context, MaterialPageRoute(builder: (_) => const CartPage())) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 74,
        width: 300,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Colors.grey.shade900, Colors.grey.shade700], begin: Alignment.centerLeft, end: Alignment.centerRight),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedOpacity(
              opacity: _checkoutVisible ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: Container(
                height: 53,
                width: 265,
                decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(40)),
                child: Center(
                  child: Text("Checkout", style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 17, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
            if (!_checkoutVisible)
              Positioned(
                left: 20 + _dragPosition,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Center(child: Image.asset('assets/cart.png', width: 24, height: 24, fit: BoxFit.contain)),
                ),
              ),
            Positioned(
              left: 80,
              right: 100,
              child: Opacity(
                opacity: opacity,
                child: const Text("Swipe > > >", style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500)),
              ),
            ),
            Positioned(
              right: 20,
              child: Opacity(
                opacity: opacity,
                child: Text(priceText, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenHeight = MediaQuery.of(context).size.height;
    final textColor = theme.textTheme.bodyLarge?.color;

    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final List<dynamic> complementaryCategories = _safeList('productComplementaryCategory');
    final List<dynamic> complementaryItems = _safeList('productComplementary');

    complementaryCategories.sort((a, b) {
      final aDefault = a['isDefault'] == true;
      final bDefault = b['isDefault'] == true;
      if (aDefault && !bDefault) return -1;
      if (!aDefault && bDefault) return 1;
      return 0;
    });

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          SizedBox(
            height: screenHeight * 0.65,
            width: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: showToppings
                        ? ToppingsListScreen(
                      key: ValueKey('toppings_${selectedToppingIndex ?? 0}'),
                      category: complementaryCategories.isNotEmpty ? complementaryCategories[selectedToppingIndex ?? 0] : null,
                      categoryIndex: selectedToppingIndex ?? 0,
                      items: complementaryItems,
                      selectedIndices: _selectedComplementaryIndices[selectedToppingIndex ?? 0] ?? <int>{},
                      onSelectionChanged: (newSelection) {
                        setState(() {
                          _selectedComplementaryIndices[selectedToppingIndex ?? 0] = newSelection;
                          _updateTotalNutrition();
                          _updateTotalPrice();
                        });
                      },
                    )
                        : _buildMediaWidget(key: const ValueKey('media')),
                  ),
                ),
                if (!showToppings && product != null)
                  Positioned(
                    bottom: 100,
                    left: 20,
                    right: 20,
                    child: Text(
                      product!['name']?.toString() ?? '',
                      textAlign: TextAlign.left,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 2),
                            blurRadius: 4,
                            color: Colors.black54,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!showToppings)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _circleImageButton('assets/Vector.png', () => Navigator.pop(context), size: 16),
                    _circleFavoriteButton(),
                  ],
                ),
              ),
            ),
          DraggableScrollableSheet(
            initialChildSize: 0.45,
            minChildSize: 0.45,
            maxChildSize: 0.78,
            builder: (context, scrollController) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                controller: scrollController,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (complementaryCategories.isNotEmpty) ...[
                      Text("Toppings", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: List.generate(complementaryCategories.length, (index) {
                              final cat = complementaryCategories[index];
                              final isSelected = selectedToppingIndex == index;
                              final selectedCount = _selectedComplementaryIndices[index]?.length ?? 0;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    if (showToppings && selectedToppingIndex == index) {
                                      showToppings = false;
                                      selectedToppingIndex = null;
                                    } else {
                                      selectedToppingIndex = index;
                                      showToppings = true;
                                    }
                                  });
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(right: 12),
                                  width: 90,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      // Cercle avec hauteur fixe pour alignement horizontal
                                      SizedBox(
                                        height: 55,
                                        width: 55,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Container(
                                              width: 55,
                                              height: 55,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: isSelected ? theme.colorScheme.primary.withOpacity(0.1) : theme.cardColor,
                                                border: Border.all(
                                                  color: isSelected ? theme.colorScheme.primary : (theme.brightness == Brightness.dark ? Colors.grey.shade700 : Colors.grey.shade300),
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: Center(
                                                child: cat['image'] != null
                                                    ? Image.network('https://www.9m2.coffee/get-public-image-server/${cat['image']}', width: 28, height: 28, fit: BoxFit.contain)
                                                    : Image.asset('assets/Add.png', width: 28, height: 28, color: theme.textTheme.bodyLarge?.color, fit: BoxFit.contain),
                                              ),
                                            ),
                                            if (selectedCount > 0)
                                              Positioned(
                                                right: 0,
                                                top: 0,
                                                child: Container(
                                                  padding: const EdgeInsets.all(4),
                                                  decoration: BoxDecoration(color: theme.colorScheme.primary, shape: BoxShape.circle),
                                                  child: Text('$selectedCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      // Texte complet sans troncature
                                      Text(
                                        cat['categoryName'] ?? '',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w500,
                                          color: textColor,
                                          height: 1.3,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    _buildNutritionSection(),
                    const SizedBox(height: 20),
                    _buildCupSizeSelector(),
                    if (_safeList('sizes').isNotEmpty) const SizedBox(height: 20),
                    _buildTemperatureSelector(),
                    if (_safeList('temperature').isNotEmpty) const SizedBox(height: 20),
                    _buildDescriptionSection(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
          Positioned(bottom: 30, left: 0, right: 0, child: Center(child: _buildSwipeButton())),
        ],
      ),
    );
  }
}

// ToppingsListScreen et _NutritionItem restent exactement identiques
// (je les laisse ici pour que le fichier soit complet)

class ToppingsListScreen extends StatefulWidget {
  final dynamic category;
  final int categoryIndex;
  final List<dynamic> items;
  final Set<int> selectedIndices;
  final Function(Set<int>) onSelectionChanged;

  const ToppingsListScreen({
    required this.category,
    required this.categoryIndex,
    required this.items,
    required this.selectedIndices,
    required this.onSelectionChanged,
    Key? key,
  }) : super(key: key);

  @override
  State<ToppingsListScreen> createState() => _ToppingsListScreenState();
}

class _ToppingsListScreenState extends State<ToppingsListScreen> {
  late Set<int> _localSelectedIndices;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _localSelectedIndices = Set.from(widget.selectedIndices);
  }

  @override
  void didUpdateWidget(covariant ToppingsListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!const SetEquality().equals(_localSelectedIndices, widget.selectedIndices)) {
      _localSelectedIndices = Set.from(widget.selectedIndices);
    }
  }

  void _closeToppings() {
    final parentState = context.findAncestorStateOfType<_ProductDetailScreenState>();
    parentState?.setState(() {
      parentState.showToppings = false;
      parentState.selectedToppingIndex = null;
    });
  }

  void _toggleSelection(int index) {
    final cat = widget.category;
    final bool multiple = cat['multiple'] == true;
    final bool required = cat['required'] == true;

    setState(() {
      if (multiple) {
        if (_localSelectedIndices.contains(index)) {
          if (required && _localSelectedIndices.length == 1) return;
          _localSelectedIndices.remove(index);
        } else {
          _localSelectedIndices.add(index);
        }
      } else {
        if (_localSelectedIndices.contains(index)) {
          if (required) return;
          _localSelectedIndices.clear();
        } else {
          _localSelectedIndices = {index};
        }
      }
    });
    widget.onSelectionChanged(_localSelectedIndices);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final cardColor = theme.cardColor;
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey.shade300;

    final categoryName = widget.category?['categoryName'] ?? 'Topping';
    final filteredItems = widget.items
        .where((item) => item['productComplementaryCategoriesId'] == widget.category?['id'])
        .toList();

    return GestureDetector(
      onVerticalDragUpdate: (details) {
        if (details.delta.dy > 12) _closeToppings();
      },
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsets.only(top: 50.0, bottom: 100.0, left: 60.0, right: 60.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Text(categoryName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: textColor)),
            const SizedBox(height: 25),
            Expanded(
              child: GridView.builder(
                controller: _scrollController,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.9 / 1.4,
                ),
                itemCount: filteredItems.length,
                shrinkWrap: true,
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 10),
                itemBuilder: (context, index) {
                  final item = filteredItems[index];
                  final isSelected = _localSelectedIndices.contains(index);
                  final price = item['pricingType'] == 'free' ? '0 QA' : '${item['price']} QA';
                  final imageUrl = item['image'] != null
                      ? 'https://www.9m2.coffee/get-public-image-server/${item['image']}'
                      : 'assets/topping.png';

                  return GestureDetector(
                    onTap: () => _toggleSelection(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: isSelected ? theme.colorScheme.primary : borderColor, width: isSelected ? 2.0 : 1),
                        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(isDark ? 0.3 : 0.1), blurRadius: 3, offset: const Offset(0, 1))],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.network(imageUrl, width: 40, height: 45, fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Image.asset('assets/topping.png', width: 40, height: 45)),
                            const SizedBox(height: 6),
                            Text(item['complementaryName'], textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: textColor)),
                            const SizedBox(height: 2),
                            Text(price, textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w400, color: textColor.withOpacity(0.6))),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionItem extends StatelessWidget {
  final String label;
  final String value;
  const _NutritionItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color;
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: textColor?.withOpacity(0.8), fontWeight: FontWeight.w400)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: textColor)),
      ],
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:neuf_metre_carre/screens/register_screen.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../theme_provider.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import 'product_detail_screen.dart';
import 'cart_page.dart';
import 'favorites_page.dart';
import 'receipts_page.dart';
import 'profile_page.dart';
import '../services/favorite_service.dart';
import '../services/cart_service.dart';
import '../services/cache_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String bannerPath = 'assets/coffee_banner.mp4';
  VideoPlayerController? _videoController;
  bool _isGif = false; // Indique si on affiche un GIF au lieu d'une vidéo
  String? _gifAssetPath; // Chemin du GIF local
  String? _gifNetworkUrl; // URL du GIF réseau
  bool cartHasItems = false;
  int _selectedIndex = 0;
  String? _profileImageUrl;
  String? _localProfileImagePath;
  bool _hasToken = false;
  String? _accessToken;
  int _selectedTabIndex = 0;
  List<String> _tabs = ['For You'];
  List<Map<String, dynamic>> _categories = [];
  bool _isLoadingCategories = true;
  List<Map<String, dynamic>> _subCategories = [];
  bool _isLoadingSubCategories = true;
  Map<int, List<Map<String, dynamic>>> _subCategoriesByMainId = {};

  Map<int, List<Map<String, dynamic>>> _allProductsByMainCategory = {};
  bool _isLoadingProducts = false;

  String _currentDescription = 'Robots brewing your coffee\nfuture starts here';
  String? _currentVideoUrl;
  List<Map<String, dynamic>> _bestDrinks = [];
  List<Map<String, dynamic>> _recommendedItems = [];
  List<Map<String, dynamic>> _redemptionItems = [];
  bool _isLoadingStaticCategory = false;
  List<FavoriteProduct> _favoriteProducts = [];
  bool _isLoadingFavorites = true;

  @override
  void initState() {
    super.initState();
    _initializeMedia();
    _loadUserProfile();
    _loadCategoriesFromCacheFirst();
    _loadFavoriteProducts();
    _refreshCartBadge();
  }

  // Charger depuis le cache d'abord pour éviter le loader
  Future<void> _loadCategoriesFromCacheFirst() async {
    // Charger les catégories depuis le cache
    final cachedCategories = await CacheService.getMainCategories();
    if (cachedCategories != null && cachedCategories.isNotEmpty && mounted) {
      final List<String> dynamicTabs = cachedCategories.map((cat) => cat['name'] as String).toList();
      setState(() {
        _categories = cachedCategories;
        _tabs = ['For You', ...dynamicTabs];
        _isLoadingCategories = false;
      });
      
      // Charger les sous-catégories depuis le cache aussi
      final cachedSubCategories = await CacheService.getSubCategories();
      if (cachedSubCategories != null && cachedSubCategories.isNotEmpty && mounted) {
        final Map<int, List<Map<String, dynamic>>> grouped = {};
        for (var sub in cachedSubCategories) {
          final mainId = sub['main_category_product_id'] as int;
          grouped.putIfAbsent(mainId, () => []).add(sub);
        }
        setState(() {
          _subCategories = cachedSubCategories;
          _subCategoriesByMainId = grouped;
          _isLoadingSubCategories = false;
        });
      }
    }
    
    // Ensuite, charger depuis l'API pour mettre à jour
    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    // Charger depuis l'API pour mettre à jour (le cache a déjà été chargé si disponible)
    try {
      final response = await http.get(
        Uri.parse('https://www.9m2.coffee/get-list-main-category-product'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final List<Map<String, dynamic>> categories = data.cast<Map<String, dynamic>>();
        final List<String> dynamicTabs = categories.map((cat) => cat['name'] as String).toList();
        
        // Sauvegarder dans le cache
        await CacheService.setMainCategories(categories);
        
        if (mounted) {
          setState(() {
            _categories = categories;
            _tabs = ['For You', ...dynamicTabs];
            _isLoadingCategories = false;
          });
          _fetchSubCategories();
        }
      }
    } catch (e) {
      print('Erreur API catégories: $e');
      if (mounted && _categories.isEmpty) {
        setState(() => _isLoadingCategories = false);
      }
    }
  }

  Future<void> _fetchSubCategories() async {
    // Charger depuis l'API pour mettre à jour (le cache a déjà été chargé si disponible)
    try {
      final response = await http.get(
        Uri.parse('https://www.9m2.coffee/get-list-sub-category-product'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final List<Map<String, dynamic>> subCats = data.cast<Map<String, dynamic>>();
        final Map<int, List<Map<String, dynamic>>> grouped = {};
        for (var sub in subCats) {
          final mainId = sub['main_category_product_id'] as int;
          grouped.putIfAbsent(mainId, () => []).add(sub);
        }
        
        // Sauvegarder dans le cache
        await CacheService.setSubCategories(subCats);
        
        if (mounted) {
          setState(() {
            _subCategories = subCats;
            _subCategoriesByMainId = grouped;
            _isLoadingSubCategories = false;
          });
        }
      }
    } catch (e) {
      print('Erreur API sous-catégories: $e');
      if (mounted && _subCategories.isEmpty) {
        setState(() => _isLoadingSubCategories = false);
      }
    }
  }

  Future<void> _fetchProductsByMainCategory(int mainCategoryId) async {
    if (_allProductsByMainCategory.containsKey(mainCategoryId)) return;

    // Essayer de charger depuis le cache d'abord
    final cachedProducts = await CacheService.getProductsByCategory(mainCategoryId);
    if (cachedProducts != null && cachedProducts.isNotEmpty) {
      if (mounted) {
        setState(() {
          _allProductsByMainCategory[mainCategoryId] = cachedProducts;
          _isLoadingProducts = false;
        });
      }
    } else {
      setState(() => _isLoadingProducts = true);
    }

    // Charger depuis l'API en arrière-plan
    try {
      final response = await http.get(
        Uri.parse('https://www.9m2.coffee/get-list-product-by-category/$mainCategoryId'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final List<Map<String, dynamic>> products = data.cast<Map<String, dynamic>>();
        
        // Sauvegarder dans le cache
        await CacheService.setProductsByCategory(mainCategoryId, products);
        
        if (mounted) {
          setState(() {
            _allProductsByMainCategory[mainCategoryId] = products;
            _isLoadingProducts = false;
          });
        }
      }
    } catch (e) {
      print('Erreur API produits catégorie $mainCategoryId: $e');
      if (mounted) {
        setState(() => _isLoadingProducts = false);
      }
    }
  }

  void _updateBannerVideo() {
    _videoController?.dispose();
    _isGif = false;
    _gifAssetPath = null;
    _gifNetworkUrl = null;
    
    if (_selectedTabIndex == 0) {
      // Réinitialiser la description pour "For You"
      _currentDescription = 'Robots brewing your coffee\nfuture starts here';
      _currentVideoUrl = null;
      // Essayer d'abord avec VideoPlayerController, si ça échoue utiliser l'image de fallback
      _videoController = VideoPlayerController.asset('assets/coffee_banner.mp4')
        ..initialize().then((_) {
          if (mounted && _videoController != null) {
            _videoController!.setLooping(true);
            _videoController!.setVolume(0);
            _videoController!.play();
            setState(() {});
          }
        }).catchError((e) {
          print("Erreur vidéo locale: $e");
          // Si la vidéo échoue, utiliser l'image de fallback
          if (mounted) {
            _isGif = true;
            _gifAssetPath = 'assets/coffee_banner.jpg'; // Image de fallback
            setState(() {});
          }
        });
      return;
    }
    final cat = _categories[_selectedTabIndex - 1];
    final videoFileName = cat['video'] as String?;
    _currentDescription = cat['description'] ?? 'Robots brewing your coffee\nfuture starts here';
    if (videoFileName != null && videoFileName.isNotEmpty) {
      final videoUrl = 'https://www.9m2.coffee/get-public-image-server/$videoFileName';
      _currentVideoUrl = videoUrl;
      
      // Vérifier si c'est un GIF (extension .gif ou si le serveur indique que c'est un GIF)
      final lowerFileName = videoFileName.toLowerCase();
      if (lowerFileName.endsWith('.gif')) {
        _isGif = true;
        _gifNetworkUrl = videoUrl;
        if (mounted) {
          setState(() {});
        }
      } else {
        // C'est une vraie vidéo
        _videoController = VideoPlayerController.network(videoUrl)
          ..initialize().then((_) {
            if (mounted && _videoController != null) {
              _videoController!.setLooping(true);
              _videoController!.setVolume(0);
              _videoController!.play();
              setState(() {});
            }
          }).catchError((e) {
            print("Erreur chargement vidéo: $e");
            // Si la vidéo échoue, essayer comme GIF
            _isGif = true;
            _gifNetworkUrl = videoUrl;
            if (mounted) {
              setState(() {});
            }
          });
      }
    } else {
      _fallbackToBlack();
    }
  }

  void _fallbackToBlack() {
    _videoController = null;
    _isGif = false;
    _gifAssetPath = null;
    _gifNetworkUrl = null;
    if (mounted) {
      setState(() {});
    }
  }

  void _initializeMedia() {
    // Essayer d'abord avec VideoPlayerController, si ça échoue utiliser l'image de fallback
    _videoController = VideoPlayerController.asset('assets/coffee_banner.mp4')
      ..initialize().then((_) {
        if (mounted && _videoController != null) {
          _videoController!.setLooping(true);
          _videoController!.setVolume(0);
          _videoController!.play();
          setState(() {});
        }
      }).catchError((e) {
        print("Erreur vidéo locale: $e");
        // Si la vidéo échoue, utiliser l'image de fallback
        if (mounted) {
          _isGif = true;
          _gifAssetPath = 'assets/coffee_banner.jpg'; // Image de fallback
          setState(() {});
        }
      });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }


  Future<void> _loadUserProfile() async {
    final token = await AuthService.getAccessToken();
    setState(() {
      _hasToken = token != null;
      _accessToken = token;
    });

    if (_hasToken) {

      final localImage = await UserService.getLocalProfileImage();
      final remoteImage = await UserService.getProfileImageUrl();
      setState(() {
        _localProfileImagePath = localImage;
        _profileImageUrl = remoteImage;
      });

      try {
        final apiImage = await UserService.loadProfileImageFromAPI();
        if (apiImage != null && apiImage.isNotEmpty && mounted) {
          final isUrl = apiImage.startsWith('http');
          setState(() {
            if (isUrl) {
              _profileImageUrl = apiImage;
            } else {
              _localProfileImagePath = apiImage;
            }
          });
        }
      } catch (_) {}
    }

    // ON CHARGE LES DONNÉES "FOR YOU" DANS TOUS LES CAS (avec ou sans token)
    _fetchStaticCategory(); // <-- Toujours appelé
  }


  Future<void> _fetchStaticCategory() async {
    setState(() => _isLoadingStaticCategory = true);

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://www.9m2.coffee/static-category'),
      );

      if (_accessToken != null && _accessToken!.isNotEmpty) {
        request.fields['token'] = _accessToken!;
      }

      final streamed = await request.send();
      final respStr = await streamed.stream.bytesToString();
      final responseBody = respStr.trim();

      if (streamed.statusCode == 200 && responseBody.isNotEmpty) {
        final Map<String, dynamic> payload = json.decode(responseBody);

        setState(() {
          _bestDrinks = List<Map<String, dynamic>>.from(payload['best_drink'] ?? []);
          _recommendedItems = List<Map<String, dynamic>>.from(payload['recommended'] ?? []);
          _redemptionItems = List<Map<String, dynamic>>.from(payload['redemption'] ?? []);
        });
      } else {
        print('static-category vide ou erreur: ${streamed.statusCode}');
        setState(() {
          _bestDrinks = [];
          _recommendedItems = [];
          _redemptionItems = [];
        });
      }
    } catch (e) {
      print('Exception static-category: $e');

      setState(() {
        _bestDrinks = [];
        _recommendedItems = [];
        _redemptionItems = [];
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingStaticCategory = false);
      }
    }
  }

  void _handleUserAvatarTap() {
    if (_hasToken) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()))
          .then((_) => _loadUserProfile());
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen()))
          .then((_) => _loadUserProfile());
    }
  }

  void _navigateToProductDetails(int productId) async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(productId: productId),
      ),
    ).then((_) {
      _refreshCartBadge();
      _loadFavoriteProducts();
    });
  }

  void _navigateToCart() {
    setState(() => _selectedIndex = 1);
    Navigator.push(context, MaterialPageRoute(builder: (_) => CartPage()))
        .then((_) {
      if (!mounted) return;
      setState(() => _selectedIndex = 0);
      _refreshCartBadge();
    });
  }

  void _navigateToFavorites() {
    setState(() => _selectedIndex = 1);
    Navigator.push(context, MaterialPageRoute(builder: (_) => FavoritesPage())).then((_) {
      if (!mounted) return;
      setState(() => _selectedIndex = 0);
      _refreshCartBadge();
      _loadFavoriteProducts();
    });
  }

  void _navigateToReceipts() {
    setState(() => _selectedIndex = 3);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ReceiptsPage()))
        .then((_) {
      if (!mounted) return;
      setState(() => _selectedIndex = 0);
      _refreshCartBadge();
    });
  }

  Future<void> _loadFavoriteProducts() async {
    final favorites = await FavoriteService.getFavorites();
    if (!mounted) return;
    setState(() {
      _favoriteProducts = favorites;
      _isLoadingFavorites = false;
    });
  }

  Future<void> _refreshCartBadge() async {
    final count = await CartService.getCartItemCount();
    if (!mounted) return;
    setState(() => cartHasItems = count > 0);
  }

  Widget _buildCategoryContent() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final backgroundColor = theme.scaffoldBackgroundColor;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final cardColor = theme.cardColor;

    if (_selectedTabIndex == 0 || _categories.isEmpty) {
      return Container(color: backgroundColor, height: 300, child: const Center(child: Text('Sélectionnez une catégorie')));
    }

    final currentMainCategory = _categories[_selectedTabIndex - 1];
    final mainId = currentMainCategory['id'] as int;
    final subList = _subCategoriesByMainId[mainId] ?? [];
    final allProducts = _allProductsByMainCategory[mainId] ?? [];

    if (!_allProductsByMainCategory.containsKey(mainId)) {
      _fetchProductsByMainCategory(mainId);
    }

    if (_isLoadingSubCategories || (_isLoadingProducts && !_allProductsByMainCategory.containsKey(mainId))) {
      return Container(color: backgroundColor, height: 300, child: const Center(child: CircularProgressIndicator()));
    }

    if (allProducts.isEmpty && _allProductsByMainCategory.containsKey(mainId)) {
      return Container(color: backgroundColor, height: 300, child: const Center(child: Text('Aucun produit disponible')));
    }

    final Map<int, List<Map<String, dynamic>>> productsBySubId = {};
    final List<Map<String, dynamic>> productsWithoutSub = [];

    for (var product in allProducts) {
      final subId = product['subCategory_id'] as int?;
      if (subId == null) {
        productsWithoutSub.add(product);
      } else {
        productsBySubId.putIfAbsent(subId, () => []).add(product);
      }
    }

    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.all(16),
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        children: [
          ...subList.map((sub) {
            final subId = sub['id'] as int;
            final name = sub['name'] as String;
            final products = productsBySubId[subId] ?? [];

            if (products.isEmpty) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionTitle(name, textColor),
                const SizedBox(height: 12),
                _buildProductListByCount(
                  productCount: products.length,
                  products: products,
                  textColor: textColor,
                  cardColor: cardColor,
                  onTap: () => _navigateToProductDetails(products[0]['id'] as int),
                ),
                const SizedBox(height: 40),
              ],
            );
          }).toList(),

          if (productsWithoutSub.isNotEmpty) ...[
            _buildSectionTitle("Others", textColor),
            const SizedBox(height: 12),
            _buildProductListByCount(
              productCount: productsWithoutSub.length,
              products: productsWithoutSub,
              textColor: textColor,
              cardColor: cardColor,
              onTap: () => _navigateToProductDetails(productsWithoutSub[0]['id'] as int),
            ),
            const SizedBox(height: 40),
          ],
        ],
      ),
    );
  }

  Widget _buildProductListByCount({
    required int productCount,
    required List<Map<String, dynamic>> products,
    required Color textColor,
    required Color cardColor,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (productCount == 0) return const SizedBox();

    if (productCount == 1) {
      final p = products[0];
      return Center(
        child: _buildFavoriteSingleItem(
          imageUrl: 'https://www.9m2.coffee/get-public-image-server/${p['img']}',
          title: p['name'],
          price: '${p['salePrice']} QR',
          textColor: textColor,
          cardColor: cardColor,
          onTap: () => _navigateToProductDetails(p['id'] as int),
          showHeart: false,
        ),
      );
    } else if (productCount == 2) {
      return Row(
        children: products.map((p) => Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 10),
            child: _buildFavoriteStyleItem(
              imageUrl: 'https://www.9m2.coffee/get-public-image-server/${p['img']}',
              title: p['name'],
              price: '${p['salePrice']} QR',
              textColor: textColor,
              cardColor: cardColor,
              onTap: () => _navigateToProductDetails(p['id'] as int),
              showHeart: false,
            ),
          ),
        )).toList(),
      );
    } else if (productCount == 3) {
      return Column(
        children: [
          Row(
            children: products.take(2).map((p) => Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _buildFavoriteStyleItem(
                  imageUrl: 'https://www.9m2.coffee/get-public-image-server/${p['img']}',
                  title: p['name'],
                  price: '${p['salePrice']} QR',
                  textColor: textColor,
                  cardColor: cardColor,
                  onTap: () => _navigateToProductDetails(p['id'] as int),
                  showHeart: false,
                ),
              ),
            )).toList(),
          ),
          const SizedBox(height: 10),
          Center(
            child: _buildFavoriteSingleItem(
              imageUrl: 'https://www.9m2.coffee/get-public-image-server/${products[2]['img']}',
              title: products[2]['name'],
              price: '${products[2]['salePrice']} QR',
              textColor: textColor,
              cardColor: cardColor,
              onTap: () => _navigateToProductDetails(products[2]['id'] as int),
              showHeart: false,
            ),
          ),
        ],
      );
    } else {
      return SizedBox(
        height: 180,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: products.length,
          itemBuilder: (context, idx) {
            final p = products[idx];
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _buildFavoriteStyleItem(
                imageUrl: 'https://www.9m2.coffee/get-public-image-server/${p['img']}',
                title: p['name'],
                price: '${p['salePrice']} QR',
                textColor: textColor,
                cardColor: cardColor,
                onTap: () => _navigateToProductDetails(p['id'] as int),
                showHeart: false,
              ),
            );
          },
        ),
      );
    }
  }

  Widget _buildSectionTitle(String title, Color textColor) {
    return Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor));
  }

  // SECTION BEST DRINKS
  Widget _buildBestDrinksSection(Color cardColor, Color textColor, bool isDark) {
    if (_isLoadingStaticCategory && _bestDrinks.isEmpty) {
      return const SizedBox(height: 160, child: Center(child: CircularProgressIndicator()));
    }
    if (_bestDrinks.isEmpty) {
      return const SizedBox(height: 160);
    }
    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _bestDrinks.length,
        itemBuilder: (context, index) {
          final item = _bestDrinks[index];
          final productId = int.tryParse(item['productId'].toString()) ?? 0;
          final imageName = item['productImage'];
          final imageUrl = imageName != null && imageName.toString().isNotEmpty
              ? 'https://www.9m2.coffee/get-public-image-server/$imageName'
              : null;

          final productName = (item['productName'] ?? 'Best Drink').toString();
          final productPrice = '${item['productPrice'] ?? '--'} QR';

          return Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _buildFavoriteStyleItem(
              imageUrl: imageUrl,
              title: productName,
              price: productPrice,
              textColor: textColor,
              cardColor: cardColor,
              onTap: () => _navigateToProductDetails(productId),
              showHeart: false,
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecommendedSection(Color textColor, bool isDark, Color cardColor) {
    if (_isLoadingStaticCategory && _recommendedItems.isEmpty) {
      return const SizedBox(height: 230, child: Center(child: CircularProgressIndicator()));
    }
    if (_recommendedItems.isEmpty) {
      return const SizedBox(height: 230);
    }
    // Couleur du texte selon le thème : blanc en dark mode, noir en light mode
    final nameTextColor = isDark ? Colors.white : Colors.black;
    final priceTextColor = isDark ? Colors.white : Colors.black;
    final arrowColor = isDark ? Colors.white : Colors.black;
    // Couleur de la bordure selon le thème (opacité réduite pour moins d'intensité)
    final borderColor = isDark ? Colors.grey.shade700.withOpacity(0.3) : Colors.grey.shade300.withOpacity(0.3);
    
    return SizedBox(
      height: 230,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _recommendedItems.length,
        itemBuilder: (context, index) {
          final item = _recommendedItems[index];
          final productId = int.tryParse(item['id'].toString()) ?? 0;
          final imageName = item['img'];
          final imageUrl = imageName != null && imageName.toString().isNotEmpty
              ? 'https://www.9m2.coffee/get-public-image-server/$imageName'
              : null;
          return GestureDetector(
            onTap: () => _navigateToProductDetails(productId),
            child: Container(
              width: 190,
              margin: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor, width: 1),
                boxShadow: isDark
                    ? [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 2))]
                    : [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    imageUrl != null
                        ? Image.network(imageUrl, height: 230, width: double.infinity, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.asset('assets/coffee.png', height: 230, width: double.infinity, fit: BoxFit.cover))
                        : Image.asset('assets/coffee.png', height: 230, width: double.infinity, fit: BoxFit.cover),
                    Positioned(
                      bottom: 40,
                      left: 12,
                      right: 12,
                      child: ScrollableProductName(
                        name: item['name'] ?? 'Recommended',
                        style: TextStyle(color: nameTextColor, fontWeight: FontWeight.bold, fontSize: 16),
                        maxLines: 2,
                      ),
                    ),
                    Positioned(bottom: 8, left: 12, child: Text('${item['price'] ?? '--'} QR', style: TextStyle(color: priceTextColor, fontSize: 13, fontWeight: FontWeight.w500))),
                    Positioned(bottom: 10, right: 10, child: Image.asset('assets/arrow_forward.png', width: 14, height: 14, fit: BoxFit.contain, color: arrowColor)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFavoriteStyleItem({
    required String? imageUrl,
    required String title,
    required String price,
    required Color textColor,
    required Color cardColor,
    required VoidCallback onTap,
    required bool showHeart,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Couleur de la bordure selon le thème (opacité réduite pour moins d'intensité)
    final borderColor = isDark ? Colors.grey.shade700.withOpacity(0.3) : Colors.grey.shade300.withOpacity(0.3);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
        height: 180,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: isDark
              ? [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 2))]
              : [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 20, left: 12, right: 12, bottom: 9),
              child: Column(
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: imageUrl != null
                          ? Image.network(
                        imageUrl,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.asset('assets/iced_coffee.png', width: 80, height: 80),
                      )
                          : Image.asset('assets/iced_coffee.png', width: 80, height: 80),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ScrollableProductName(
                    name: title,
                    style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w400),
                  ),
                  const Spacer(),
                  Text(
                    price,
                    style: TextStyle(color: textColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 10,
              right: 8,
              child: Image.asset(
                'assets/arrow_forward.png',
                width: 12,
                height: 12,
                fit: BoxFit.contain,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoriteSingleItem({
    required String? imageUrl,
    required String title,
    required String price,
    required Color textColor,
    required Color cardColor,
    required VoidCallback onTap,
    required bool showHeart,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 174,
        width: 408,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDark
              ? [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 2))]
              : [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: imageUrl != null
                        ? Image.network(imageUrl, width: 80, height: 80, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.asset('assets/iced_coffee.png', width: 80, height: 80))
                        : Image.asset('assets/iced_coffee.png', width: 80, height: 80),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScrollableProductName(
                          name: title,
                          style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w700),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 40),
                        Text(price, style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w400)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(bottom: 40, right: 12, child: Image.asset('assets/arrow_forward.png', width: 15, height: 15, fit: BoxFit.contain, color: textColor)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bool isForYou = _selectedTabIndex == 0;
    final Widget bodyContent = isForYou ? _buildForYouContent(context) : _buildCategoryContent();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              height: 520,
              width: double.infinity,
              decoration: const BoxDecoration(color: Colors.black),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _isGif
                      ? (_gifAssetPath != null
                          ? Image.asset(
                              _gifAssetPath!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(color: Colors.black);
                              },
                            )
                          : _gifNetworkUrl != null
                              ? Image.network(
                                  _gifNetworkUrl!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(color: Colors.black);
                                  },
                                )
                              : Container(color: Colors.black))
                      : _videoController != null && _videoController!.value.isInitialized
                          ? FittedBox(
                              fit: BoxFit.cover,
                              child: SizedBox(
                                width: _videoController!.value.size.width,
                                height: _videoController!.value.size.height,
                                child: VideoPlayer(_videoController!),
                              ),
                            )
                          : Container(color: Colors.black),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.black.withOpacity(0.2), Colors.black.withOpacity(0.3)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 60,
                    left: 20,
                    right: 20,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Image.asset('assets/Logo white.png', height: 36),
                            const SizedBox(width: 10),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Qatar Location', style: TextStyle(color: Colors.white, fontSize: 14)),
                                Text('OPEN', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w300)),
                              ],
                            ),
                          ],
                        ),
                        GestureDetector(onTap: _handleUserAvatarTap, child: _buildUserAvatar()),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 50),
                      child: Text(
                        _selectedTabIndex == 0 ? 'Robots brewing your coffee\nfuture starts here' : _currentDescription,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 22, height: 1.4),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 5,
                    left: 0,
                    right: 0,
                    child: SizedBox(
                      height: 40,
                      child: _isLoadingCategories
                          ? const Center(child: CircularProgressIndicator(color: Colors.white))
                          : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: _tabs.asMap().entries.map((entry) {
                            int index = entry.key;
                            String title = entry.value;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedTabIndex = index;
                                  _updateBannerVideo();
                                  if (index > 0) {
                                    final mainId = _categories[index - 1]['id'] as int;
                                    _fetchProductsByMainCategory(mainId);
                                  }
                                });
                              },
                              child: _TabItem(title: title, selected: _selectedTabIndex == index),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            bodyContent,
          ],
        ),
      ),
      bottomNavigationBar: Container(
        height: 75,
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Colors.grey.shade900, Colors.grey.shade700], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            GestureDetector(onTap: () => setState(() => _selectedIndex = 0), child: _BottomNavItem(iconPath: 'assets/home.png', label: "Home", selected: _selectedIndex == 0)),
            GestureDetector(onTap: _navigateToCart, child: _BottomNavItem(iconPath: 'assets/cart.png', label: "Cart", showBadge: cartHasItems, selected: _selectedIndex == 1)),
            GestureDetector(onTap: _navigateToFavorites, child: _BottomNavItem(iconPath: 'assets/favorite.png', label: "Favorite", selected: _selectedIndex == 2)),
            GestureDetector(onTap: _navigateToReceipts, child: _BottomNavItem(iconPath: 'assets/receipt.png', label: "Receipt", selected: _selectedIndex == 3)),
          ],
        ),
      ),
    );
  }

  Widget _buildUserAvatar() {
    if (_localProfileImagePath != null) {
      try {
        final file = File(_localProfileImagePath!);
        if (file.existsSync()) return CircleAvatar(radius: 18, backgroundColor: const Color(0xFFB6B6B6), backgroundImage: FileImage(file));
      } catch (e) {
        print('Erreur image locale: $e');
      }
    }
    if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 18,
        backgroundColor: const Color(0xFFB6B6B6),
        backgroundImage: NetworkImage(_profileImageUrl!),
        onBackgroundImageError: (_, __) {
          // Différer le setState jusqu'à la fin du frame actuel pour éviter l'erreur "Build scheduled during frame"
          SchedulerBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _profileImageUrl = null);
            }
          });
        },
      );
    }
    return const CircleAvatar(radius: 18, backgroundColor: Color(0xFFB6B6B6), child: Icon(Icons.person_add, color: Colors.white, size: 20));
  }

  // MODIFIÉ ICI : Suppression du DiscountPopup + Recommended mis à sa place
  Widget _buildForYouContent(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = theme.cardColor;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // === Recommended prend maintenant la place du DiscountPopup ===
        Container(
          color: theme.scaffoldBackgroundColor,
          width: double.infinity,
          padding: const EdgeInsets.only(top: 20, left: 16, right: 16, bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Recommended", style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 18),
              _buildRecommendedSection(textColor, isDark, cardColor),
            ],
          ),
        ),

        // Best drinks
        Container(
          color: theme.scaffoldBackgroundColor,
          width: double.infinity,
          padding: const EdgeInsets.only(top: 20, left: 16, right: 16, bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Best drinks', style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 18),
              _buildBestDrinksSection(cardColor, textColor, isDark),
            ],
          ),
        ),

        // Favorites + Reorder
        Container(
          color: theme.scaffoldBackgroundColor,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isLoadingFavorites)
                const Center(child: CircularProgressIndicator())
              else if (_favoriteProducts.isNotEmpty) ...[
                Text("Favorites", style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                _FavoritesSection(
                  favorites: _favoriteProducts,
                  onTap: (id) => _navigateToProductDetails(id),
                  isDark: isDark,
                ),
              ],
              if (_favoriteProducts.isNotEmpty && _redemptionItems.isNotEmpty) const SizedBox(height: 20),

              if (_redemptionItems.isNotEmpty) ...[
                Text("Reorder", style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                _ReorderRedemptionSection(
                  items: _redemptionItems,
                  textColor: textColor,
                  isDark: isDark,
                  onTap: (id) => _navigateToProductDetails(id),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 40), // espace final
      ],
    );
  }
}

// ====================================================================
// Tout le reste du code reste 100% identique (ScrollableProductName, sections, etc.)
// ====================================================================

class ScrollableProductName extends StatelessWidget {
  final String name;
  final TextStyle style;
  final int maxLines;

  const ScrollableProductName({
    Key? key,
    required this.name,
    required this.style,
    this.maxLines = 2,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : double.infinity;
        final textSpan = TextSpan(text: name, style: style);
        final textPainter = TextPainter(
          text: textSpan,
          textDirection: TextDirection.ltr,
          maxLines: maxLines,
        )..layout(maxWidth: maxWidth);

        final isOverflowing = textPainter.didExceedMaxLines || textPainter.width > maxWidth;

        if (!isOverflowing) {
          return Text(name, style: style, maxLines: maxLines, overflow: TextOverflow.ellipsis);
        }

        return SizedBox(
          width: maxWidth,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Text(name, style: style),
          ),
        );
      },
    );
  }
}
// ==========================================================================

class _FavoritesSection extends StatelessWidget {
  final List<FavoriteProduct> favorites;
  final ValueChanged<int> onTap;
  final bool isDark;
  const _FavoritesSection({required this.favorites, required this.onTap, required this.isDark});
  @override
  Widget build(BuildContext context) {
    final count = favorites.length;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? Colors.white : Colors.black;
    if (count == 1) {
      return _FavoriteItem(product: favorites.first, isDark: isDark, onTap: onTap);
    }
    else if (count == 2) {
      // Couleur de la bordure selon le thème (opacité réduite pour moins d'intensité)
      final borderColor = isDark ? Colors.grey.shade700.withOpacity(0.3) : Colors.grey.shade300.withOpacity(0.3);
      return Row(
        children: favorites.map((product) => Expanded(
          child: GestureDetector(
            onTap: () => onTap(product.id),
            child: Container(
              height: 180,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Stack(
                children: [
                  const Positioned(top: 8, left: 8, child: Image(image: AssetImage('assets/Heart.png'), width: 20, height: 20, color: Colors.red)),
                  Padding(
                    padding: const EdgeInsets.only(top: 25, left: 12, right: 12, bottom: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(child: _buildProductImage(product.image, width: 70, height: 70)),
                        const SizedBox(height: 6),
                        Expanded(
                          child: ScrollableProductName(
                            name: product.name,
                            style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600),
                            maxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('${_formatPrice(product.price)} QR', textAlign: TextAlign.left, style: TextStyle(color: textColor, fontSize: 11)),
                      ],
                    ),
                  ),
                  Positioned(bottom: 16, right: 8, child: Image.asset('assets/arrow_forward.png', width: 16, height: 16, fit: BoxFit.contain, color: textColor)),
                ],
              ),
            ),
          ),
        )).toList(),
      );
    } else if (count >= 3) {
      // Couleur de la bordure selon le thème (opacité réduite pour moins d'intensité)
      final borderColor = isDark ? Colors.grey.shade700.withOpacity(0.3) : Colors.grey.shade300.withOpacity(0.3);
      return SizedBox(
        height: 200,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: favorites.length,
          itemBuilder: (context, index) => GestureDetector(
            onTap: () => onTap(favorites[index].id),
            child: Container(
              width: 120,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Stack(
                children: [
                  const Positioned(top: 8, left: 8, child: Image(image: AssetImage('assets/Heart.png'), width: 20, height: 20, color: Colors.red)),
                  Padding(
                    padding: const EdgeInsets.only(top: 25, left: 12, right: 12, bottom: 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Align(alignment: Alignment.topCenter, child: _buildProductImage(favorites[index].image, width: 80, height: 80)),
                        const SizedBox(height: 8),
                        ScrollableProductName(
                          name: favorites[index].name,
                          style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w400),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 13),
                        Text('${_formatPrice(favorites[index].price)} QR', textAlign: TextAlign.left, style: TextStyle(color: textColor, fontSize: 12)),
                      ],
                    ),
                  ),
                  Positioned(bottom: 22, right: 8, child: Image.asset('assets/arrow_forward.png', width: 14, height: 14, fit: BoxFit.contain, color: textColor)),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _FavoriteItem extends StatelessWidget {
  final FavoriteProduct product;
  final ValueChanged<int> onTap;
  final bool isDark;
  const _FavoriteItem({required this.product, required this.isDark, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? Colors.white : Colors.black;
    // Couleur de la bordure selon le thème (opacité réduite pour moins d'intensité)
    final borderColor = isDark ? Colors.grey.shade700.withOpacity(0.3) : Colors.grey.shade300.withOpacity(0.3);
    return GestureDetector(
      onTap: () => onTap(product.id),
      child: Container(
        height: 174,
        width: 408,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildProductImage(product.image, width: 80, height: 80),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScrollableProductName(
                          name: product.name,
                          style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w700),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 40),
                        Text('${_formatPrice(product.price)} QR', style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w400)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(top: 12, left: 12, child: Image(image: AssetImage('assets/Heart.png'), width: 20, height: 20, color: Colors.red)),
            Positioned(bottom: 12, right: 12, child: Image.asset('assets/arrow_forward.png', width: 18, height: 18, fit: BoxFit.contain, color: textColor)),
          ],
        ),
      ),
    );
  }
}

Widget _buildProductImage(String? imagePath, {double width = 80, double height = 80}) {
  if (imagePath != null && imagePath.isNotEmpty) {
    return Image.network(
      'https://www.9m2.coffee/get-public-image-server/$imagePath',
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Image.asset('assets/iced_coffee.png', width: width, height: height, fit: BoxFit.cover),
    );
  }
  return Image.asset('assets/iced_coffee.png', width: width, height: height, fit: BoxFit.cover);
}

String _formatPrice(double price) {
  if (price == 0) return '--';
  return price % 1 == 0 ? price.toInt().toString() : price.toStringAsFixed(2);
}

class _ReorderRedemptionSection extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final Color textColor;
  final bool isDark;
  final ValueChanged<int> onTap;

  const _ReorderRedemptionSection({
    required this.items,
    required this.textColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    if (items.length == 1) {
      return _buildSingleCard(context, items.first);
    }

    if (items.length == 2) {
      return Row(
        children: List.generate(items.length, (index) {
          final item = items[index];
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index == items.length - 1 ? 0 : 12),
              child: _buildDoubleCard(context, item),
            ),
          );
        }),
      );
    }

    return SizedBox(
      height: 160,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return Padding(
            padding: EdgeInsets.only(right: index == items.length - 1 ? 0 : 12),
            child: _buildCompactCard(context, item),
          );
        },
      ),
    );
  }

  Widget _buildSingleCard(BuildContext context, Map<String, dynamic> item) {
    final cardColor = Theme.of(context).cardColor;
    final productId = _extractProductId(item);
    final imageUrl = _imageUrl(item['productImage']);
    final priceLabel = _formatPrice(item['productPrice']);
    final name = (item['productName'] ?? 'Reorder item').toString();

    return GestureDetector(
      onTap: () => onTap(productId),
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDark
              ? [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 2))]
              : [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  _buildImage(imageUrl, width: 80, height: 80),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScrollableProductName(
                          name: name,
                          style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w400),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '$priceLabel QR',
                          style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(color: const Color(0xFFF3F3F3), borderRadius: BorderRadius.circular(30)),
                child: Row(
                  children: const [
                    Text("reorder", style: TextStyle(color: Colors.black, fontSize: 14, fontWeight: FontWeight.w600)),
                    SizedBox(width: 6),
                    Icon(Icons.add, size: 18, color: Colors.black),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoubleCard(BuildContext context, Map<String, dynamic> item) {
    final cardColor = Theme.of(context).cardColor;
    final productId = _extractProductId(item);
    final imageUrl = _imageUrl(item['productImage']);
    final priceLabel = _formatPrice(item['productPrice']);
    final name = (item['productName'] ?? 'Reorder item').toString();

    return GestureDetector(
      onTap: () => onTap(productId),
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDark
              ? [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 2))]
              : [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Stack(
          children: [
            Positioned(top: 16, left: 16, child: _buildImage(imageUrl, width: 70, height: 70)),
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScrollableProductName(
                          name: name,
                          style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w400),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$priceLabel QR',
                          style: TextStyle(color: textColor, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(color: Color(0xFFF3F3F3), shape: BoxShape.circle),
                    child: const Icon(Icons.add, size: 18, color: Colors.black),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactCard(BuildContext context, Map<String, dynamic> item) {
    final cardColor = Theme.of(context).cardColor;
    final productId = _extractProductId(item);
    final imageUrl = _imageUrl(item['productImage']);
    final priceLabel = _formatPrice(item['productPrice']);
    final name = (item['productName'] ?? 'Reorder item').toString();

    return GestureDetector(
      onTap: () => onTap(productId),
      child: Container(
        width: 140,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDark
              ? [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 2))]
              : [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildImage(imageUrl, width: 80, height: 80),
              const SizedBox(height: 6),
              Expanded(
                child: ScrollableProductName(
                  name: name,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                  maxLines: 2,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$priceLabel QR',
                    style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(color: Color(0xFFF3F3F3), shape: BoxShape.circle),
                    child: const Icon(Icons.add, size: 14, color: Colors.black),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage(String? imageUrl, {double width = 70, double height = 70}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: imageUrl != null
          ? Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset('assets/iced_coffee.png', width: width, height: height, fit: BoxFit.cover),
      )
          : Image.asset('assets/iced_coffee.png', width: width, height: height, fit: BoxFit.cover),
    );
  }

  int _extractProductId(Map<String, dynamic> item) {
    final dynamic raw = item['productId'] ?? item['id'];
    if (raw == null) return 0;
    return int.tryParse(raw.toString()) ?? 0;
  }

  String _formatPrice(dynamic value) {
    if (value == null) return '--';
    final str = value.toString();
    return str.trim().isEmpty ? '--' : str;
  }

  String? _imageUrl(dynamic imageName) {
    if (imageName == null) return null;
    final name = imageName.toString().trim();
    if (name.isEmpty) return null;
    return 'https://www.9m2.coffee/get-public-image-server/$name';
  }
}

class _TabItem extends StatelessWidget {
  final String title;
  final bool selected;
  const _TabItem({required this.title, this.selected = false});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 20),
      child: Text(
        title,
        style: TextStyle(color: selected ? Colors.white : Colors.white54, fontSize: 16, fontWeight: selected ? FontWeight.bold : FontWeight.normal),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final String iconPath;
  final String label;
  final bool selected;
  final bool showBadge;
  const _BottomNavItem({required this.iconPath, required this.label, this.selected = false, this.showBadge = false});
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          children: [
            Image.asset(iconPath, height: 24, color: selected ? const Color(0xFFB2FF59) : Colors.white),
            if (showBadge) const Positioned(top: 0, right: 0, child: CircleAvatar(radius: 4, backgroundColor: Colors.red)),
          ],
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: selected ? const Color(0xFFB2FF59) : Colors.white, fontSize: 12)),
      ],
    );
  }
}
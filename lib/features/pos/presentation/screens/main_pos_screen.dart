import 'package:flutter/material.dart';
import 'package:odoo_pos/core/theme/app_theme.dart';
import 'package:odoo_pos/core/models/odoo_models.dart';
import 'package:odoo_pos/core/services/odoo_service.dart';
import 'package:flutter/foundation.dart'; // Added for kDebugMode

class MainPosScreen extends StatefulWidget {
  final OdooPosConfig posConfig;
  
  const MainPosScreen({
    super.key,
    required this.posConfig,
  });

  @override
  State<MainPosScreen> createState() => _MainPosScreenState();
}

class _MainPosScreenState extends State<MainPosScreen> {
  final OdooService _odooService = OdooService();
  List<OdooProduct> _products = [];
  List<OdooProductCategory> _categories = [];
  List<OdooTax> _taxes = [];
  List<CartItem> _cartItems = [];
  OdooProductCategory? _selectedCategory;
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      print('MainPosScreen: Starting to load enhanced POS data...');

      // Load products, categories, and taxes using the enhanced method
      final posData = await _odooService.getPosData();
      final productsResult = posData['products']!;
      final categoriesResult = posData['categories']!;
      final taxesResult = posData['taxes']!;

      if (mounted) {
        // Parse products
                 if (productsResult.success && productsResult.data is List) {
           try {
             final List<dynamic> data = productsResult.data;
             _products = data.map((json) {
               try {
                 final product = OdooProduct.fromJson(json);
                 print('MainPosScreen: Parsed product: ${product.name}');
                 print('MainPosScreen:   - Has attributes: ${product.attributeLines?.length ?? 0}');
                 print('MainPosScreen:   - Has variants: ${product.variants?.length ?? 0}');
                 print('MainPosScreen:   - isConfigurable: ${product.isConfigurable}');
                 print('MainPosScreen:   - needToConfigure: ${product.needToConfigure}');
                 if (product.attributeLines != null && product.attributeLines!.isNotEmpty) {
                   for (final attr in product.attributeLines!) {
                     print('MainPosScreen:     Attribute: ${attr.attributeName} (${attr.productTemplateValueIds.length} values)');
                     for (final value in attr.productTemplateValueIds) {
                       print('MainPosScreen:       Value: ${value.name} (ID: ${value.id})');
                     }
                   }
                 }
                 if (product.variants != null && product.variants!.isNotEmpty) {
                   print('MainPosScreen:     Variants: ${product.variants!.length}');
                   for (final variant in product.variants!) {
                     print('MainPosScreen:       Variant: ${variant.name} (ID: ${variant.id})');
                     if (variant.attributeValues != null) {
                       print('MainPosScreen:         Attribute values: ${variant.attributeValues}');
                     }
                   }
                 }
                 return product;
               } catch (e) {
                 print('MainPosScreen: Error parsing product: $e');
                 print('MainPosScreen: Product data: $json');
                 rethrow;
               }
             }).toList();
             print('MainPosScreen: Successfully parsed ${_products.length} enhanced products');
           } catch (e) {
             print('MainPosScreen: Error parsing products: $e');
             _errorMessage = 'Error parsing products: ${e.toString()}';
           }
         } else {
           print('MainPosScreen: Products fetch failed: ${productsResult.error}');
         }

        // Parse categories
        if (categoriesResult.success && categoriesResult.data is List) {
          try {
            final List<dynamic> data = categoriesResult.data;
            _categories = data.map((json) {
              try {
                return OdooProductCategory.fromJson(json);
              } catch (e) {
                print('MainPosScreen: Error parsing category: $e');
                print('MainPosScreen: Category data: $json');
                rethrow;
              }
            }).toList();
            print('MainPosScreen: Successfully parsed ${_categories.length} enhanced categories');
          } catch (e) {
            print('MainPosScreen: Error parsing categories: ${e.toString()}');
            if (_errorMessage == null) {
              _errorMessage = 'Error parsing categories: ${e.toString()}';
            }
          }
        } else {
          print('MainPosScreen: Categories fetch failed: ${categoriesResult.error}');
        }

        // Parse taxes
        if (taxesResult.success && taxesResult.data is List) {
          try {
            final List<dynamic> data = taxesResult.data;
            _taxes = data.map((json) {
              try {
                return OdooTax.fromJson(json);
              } catch (e) {
                print('MainPosScreen: Error parsing tax: $e');
                print('MainPosScreen: Tax data: $json');
                rethrow;
              }
            }).toList();
            print('MainPosScreen: Successfully parsed ${_taxes.length} enhanced taxes');
          } catch (e) {
            print('MainPosScreen: Error parsing taxes: ${e.toString()}');
            if (_errorMessage == null) {
              _errorMessage = 'Error parsing taxes: ${e.toString()}';
            }
          }
        } else {
          print('MainPosScreen: Taxes fetch failed: ${taxesResult.error}');
        }

        // Set error message if all failed
        if (!productsResult.success && !categoriesResult.success && !taxesResult.success) {
          _errorMessage = 'Failed to load data from server';
        } else if (_products.isEmpty && _categories.isEmpty && _taxes.isEmpty) {
          _errorMessage = 'No data available';
        }
      }
    } catch (e) {
      print('MainPosScreen: Exception in _loadData: $e');
      if (mounted) {
        _errorMessage = 'Error: ${e.toString()}';
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<OdooProduct> get _filteredProducts {
    List<OdooProduct> filtered = _products;
    
    // Filter by category
    if (_selectedCategory != null) {
      filtered = filtered.where((product) => 
        product.categoryId == _selectedCategory!.id ||
        (product.posCategoryIds?.contains(_selectedCategory!.id) ?? false)
      ).toList();
    }
    
    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((product) => 
        product.searchString.toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }
    
    return filtered;
  }

  void _addToCart(OdooProduct product) {
    print('MainPosScreen: Adding product to cart: ${product.name}');
    print('MainPosScreen: Product has attributes: ${product.attributeLines?.length ?? 0}');
    print('MainPosScreen: Product has variants: ${product.variants?.length ?? 0}');
    print('MainPosScreen: Product isConfigurable: ${product.isConfigurable}');
    print('MainPosScreen: Product needToConfigure: ${product.needToConfigure}');
    
    // Check if product actually has meaningful attributes (not empty arrays)
    bool hasRealAttributes = false;
    if (product.attributeLines != null && product.attributeLines!.isNotEmpty) {
      for (final attr in product.attributeLines!) {
        if (attr.productTemplateValueIds.isNotEmpty) {
          hasRealAttributes = true;
          print('MainPosScreen: Found real attribute: ${attr.attributeName} with ${attr.productTemplateValueIds.length} values');
          break;
        }
      }
    }
    
    // Check if product has meaningful variants (not empty arrays)
    bool hasRealVariants = false;
    if (product.variants != null && product.variants!.isNotEmpty) {
      hasRealVariants = true;
      print('MainPosScreen: Found real variants: ${product.variants!.length}');
    }
    
    print('MainPosScreen: Has real attributes: $hasRealAttributes');
    print('MainPosScreen: Has real variants: $hasRealVariants');
    
    // Only show popup if product has REAL attributes or variants (not empty arrays)
    if (hasRealAttributes && !hasRealVariants) {
      print('MainPosScreen: Showing product configuration dialog (has attributes, no variants)');
      _showProductConfigurationDialog(product);
      return;
    }
    
    if (hasRealVariants) {
      print('MainPosScreen: Showing variant selection dialog (has variants)');
      _showVariantSelectionDialog(product);
      return;
    }

    print('MainPosScreen: Adding simple product directly to cart (no attributes, no variants)');
    // Simple product without real attributes or variants - add directly to cart
    final existingIndex = _cartItems.indexWhere((item) => item.product.id == product.id);
    
    if (existingIndex >= 0) {
      setState(() {
        _cartItems[existingIndex].quantity++;
      });
    } else {
      setState(() {
        _cartItems.add(CartItem(product: product, quantity: 1));
      });
    }
  }

  void _showVariantSelectionDialog(OdooProduct product) {
    showDialog(
      context: context,
      builder: (context) => VariantSelectionDialog(
        product: product,
        onAddToCart: (selectedVariant) {
          // Add selected variant to cart
          final cartItem = CartItem(
            product: selectedVariant,
            quantity: 1,
            selectedAttributes: {'variant': selectedVariant.name},
          );
          setState(() {
            _cartItems.add(cartItem);
          });
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _showProductConfigurationDialog(OdooProduct product) {
    showDialog(
      context: context,
      builder: (context) => ProductConfigurationDialog(
        product: product,
        onAddToCart: (configuredProduct, selectedAttributes) {
          // Add configured product to cart
          final cartItem = CartItem(
            product: configuredProduct,
            quantity: 1,
            selectedAttributes: selectedAttributes,
          );
          setState(() {
            _cartItems.add(cartItem);
          });
          Navigator.of(context).pop();
        },
      ),
    );
  }

  double _calculateTaxAmount(double baseAmount, List<int>? taxIds) {
    if (taxIds == null || taxIds.isEmpty) return 0.0;
    
    double totalTax = 0.0;
    for (final taxId in taxIds) {
      final tax = _taxes.firstWhere((t) => t.id == taxId, orElse: () => OdooTax(
        id: 0, name: '', amount: 0.0, priceInclude: false, amountType: 'percent'
      ));
      totalTax += tax.getTaxAmount(baseAmount);
    }
    return totalTax;
  }

  double get _cartSubtotal {
    return _cartItems.fold(0.0, (sum, item) => sum + (item.product.listPrice * item.quantity));
  }

  double get _cartTaxAmount {
    return _cartItems.fold(0.0, (sum, item) => 
      sum + _calculateTaxAmount(item.product.listPrice * item.quantity, item.product.taxesIds)
    );
  }

  double get _cartTotal => _cartSubtotal + _cartTaxAmount;

  void _removeFromCart(int index) {
    setState(() {
      _cartItems.removeAt(index);
    });
  }

  void _updateQuantity(int index, int quantity) {
    if (quantity <= 0) {
      _removeFromCart(index);
    } else {
      setState(() {
        _cartItems[index].quantity = quantity;
      });
    }
  }

  void _clearCart() {
    setState(() {
      _cartItems.clear();
    });
  }

  void _proceedToPayment() {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cart is empty'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    // TODO: Navigate to payment screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payment functionality coming soon!'),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

  void _debugApiCalls() async {
    print('MainPosScreen: Starting debug API calls...');
    
    // Test product filters to see what's available
    await _odooService.debugProductFilters();
    
    // Test category API call
    await _odooService.debugApiCall('product.category', ['name', 'parent_id']);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Debug info printed to console'),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

  void _showDebugInfo() {
    print('MainPosScreen: Enhanced Product Data:');
    
    int productsWithPopups = 0;
    int productsDirectAdd = 0;
    
    for (final product in _products) {
      print('Product ID: ${product.id}, Name: ${product.name}, Attributes: ${product.attributeLines?.length}, Variants: ${product.variants?.length}');
      
      // Count products that will show popups vs. direct add
      bool hasRealAttributes = false;
      if (product.attributeLines != null && product.attributeLines!.isNotEmpty) {
        for (final attr in product.attributeLines!) {
          if (attr.productTemplateValueIds.isNotEmpty) {
            hasRealAttributes = true;
            break;
          }
        }
      }
      
      bool hasRealVariants = false;
      if (product.variants != null && product.variants!.isNotEmpty) {
        hasRealVariants = true;
      }
      
      if (hasRealAttributes || hasRealVariants) {
        productsWithPopups++;
      } else {
        productsDirectAdd++;
      }
      
      if (product.attributeLines != null) {
        for (final attrLine in product.attributeLines!) {
          print('  Attribute: ${attrLine.attributeName}, Values: ${attrLine.productTemplateValueIds.length}');
          for (final value in attrLine.productTemplateValueIds) {
            print('    Value ID: ${value.id}, Name: ${value.name}');
          }
        }
      }
      if (product.variants != null) {
        print('  Variants: ${product.variants!.length}');
        for (final variant in product.variants!) {
          print('    Variant ID: ${variant.id}, Name: ${variant.name}, Price: ${variant.listPrice}');
          if (variant.attributeValues != null) {
            print('      Attribute Values:');
            for (final entry in variant.attributeValues!.entries) {
              print('        ${entry.key}: ${entry.value}');
            }
          }
        }
      }
      print('  Taxes: ${product.taxesIds?.length}');
      if (product.taxesIds != null) {
        for (final taxId in product.taxesIds!) {
          print('    Tax ID: $taxId');
        }
      }
    }
    
    print('MainPosScreen: Summary:');
    print('  - Products that will show popups: $productsWithPopups');
    print('  - Products that will be added directly: $productsDirectAdd');
    print('  - Total products: ${_products.length}');
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Debug info printed to console\nPopups: $productsWithPopups, Direct: $productsDirectAdd'),
        backgroundColor: AppTheme.primaryColor,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _testAvailableFields() async {
    print('MainPosScreen: Testing available fields...');
    await _odooService.debugAvailableFields();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Field testing completed - check console for results'),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

  void _testVariantDialog() async {
    print('MainPosScreen: Testing Variant Selection Dialog...');
    final product = _products.firstWhere((p) => p.variants != null && p.variants!.isNotEmpty);
    if (product.variants == null || product.variants!.isEmpty) {
      print('MainPosScreen: No product with variants found for testing.');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No product with variants found for testing.'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => VariantSelectionDialog(
        product: product,
        onAddToCart: (selectedVariant) {
          print('MainPosScreen: Selected variant for testing: ${selectedVariant.name} (ID: ${selectedVariant.id})');
          final cartItem = CartItem(
            product: selectedVariant,
            quantity: 1,
            selectedAttributes: {'variant': selectedVariant.name},
          );
          setState(() {
            _cartItems.add(cartItem);
          });
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _testConfigDialog() async {
    print('MainPosScreen: Testing Product Configuration Dialog...');
    final product = _products.firstWhere((p) => p.attributeLines != null && p.attributeLines!.isNotEmpty);
    if (product.attributeLines == null || product.attributeLines!.isEmpty) {
      print('MainPosScreen: No product with attributes found for testing.');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No product with attributes found for testing.'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => ProductConfigurationDialog(
        product: product,
        onAddToCart: (configuredProduct, selectedAttributes) {
          print('MainPosScreen: Configuring product for testing: ${configuredProduct.name} (ID: ${configuredProduct.id})');
          print('MainPosScreen:   Selected Attributes: $selectedAttributes');
          final cartItem = CartItem(
            product: configuredProduct,
            quantity: 1,
            selectedAttributes: selectedAttributes,
          );
          setState(() {
            _cartItems.add(cartItem);
          });
          Navigator.of(context).pop();
        },
      ),
    );
  }

  int _getProductsWithPopupsCount() {
    int count = 0;
    for (final product in _products) {
      bool hasRealAttributes = false;
      bool hasRealVariants = false;

      if (product.attributeLines != null && product.attributeLines!.isNotEmpty) {
        for (final attr in product.attributeLines!) {
          if (attr.productTemplateValueIds.isNotEmpty) {
            hasRealAttributes = true;
            break;
          }
        }
      }

      if (product.variants != null && product.variants!.isNotEmpty) {
        hasRealVariants = true;
      }

      if (hasRealAttributes && !hasRealVariants) {
        count++;
      }
    }
    return count;
  }

  int _getProductsWithVariantsCount() {
    int count = 0;
    for (final product in _products) {
      if (product.variants != null && product.variants!.isNotEmpty) {
        count++;
      }
    }
    return count;
  }

  int _getProductsDirectAddCount() {
    int count = 0;
    for (final product in _products) {
      bool hasRealAttributes = false;
      bool hasRealVariants = false;

      if (product.attributeLines != null && product.attributeLines!.isNotEmpty) {
        for (final attr in product.attributeLines!) {
          if (attr.productTemplateValueIds.isNotEmpty) {
            hasRealAttributes = true;
            break;
          }
        }
      }

      if (product.variants != null && product.variants!.isNotEmpty) {
        hasRealVariants = true;
      }

      if (!hasRealAttributes && !hasRealVariants) {
        count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('POS - ${widget.posConfig.name}'),
            if (_products.isNotEmpty) ...[
              Text(
                '${_getProductsWithPopupsCount()} popups, ${_getProductsWithVariantsCount()} variants, ${_getProductsDirectAddCount()} direct',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white70,
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: _isLoading ? null : _debugApiCalls,
            tooltip: 'Debug API Calls',
          ),
          IconButton(
            icon: const Icon(Icons.info),
            onPressed: _isLoading ? null : _showDebugInfo,
            tooltip: 'Show Debug Info',
          ),
          IconButton(
            icon: const Icon(Icons.science),
            onPressed: _isLoading ? null : _testAvailableFields,
            tooltip: 'Test Available Fields',
          ),
          IconButton(
            icon: const Icon(Icons.play_arrow),
            onPressed: _isLoading ? null : _testVariantDialog,
            tooltip: 'Test Variant Dialog',
          ),
          IconButton(
            icon: const Icon(Icons.settings_applications),
            onPressed: _isLoading ? null : _testConfigDialog,
            tooltip: 'Test Config Dialog',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // TODO: Open settings
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
                      const SizedBox(height: 16),
                      Text(_errorMessage!, style: Theme.of(context).textTheme.bodyLarge),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Row(
                  children: [
                    // Left side - Products
                    Expanded(
                      flex: 2,
                      child: Column(
                        children: [
                          // Search and filters
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                // Search bar
                                TextField(
                                  decoration: const InputDecoration(
                                    hintText: 'Search products...',
                                    prefixIcon: Icon(Icons.search),
                                    border: OutlineInputBorder(),
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      _searchQuery = value;
                                    });
                                  },
                                ),
                                const SizedBox(height: 16),
                                // Category filter
                                if (_categories.isNotEmpty)
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        FilterChip(
                                          label: const Text('All'),
                                          selected: _selectedCategory == null,
                                          onSelected: (selected) {
                                            setState(() {
                                              _selectedCategory = null;
                                            });
                                          },
                                        ),
                                        const SizedBox(width: 8),
                                        ..._categories.map((category) => Padding(
                                          padding: const EdgeInsets.only(right: 8),
                                          child: FilterChip(
                                            label: Text(category.name),
                                            selected: _selectedCategory?.id == category.id,
                                            onSelected: (selected) {
                                              setState(() {
                                                _selectedCategory = selected ? category : null;
                                              });
                                            },
                                          ),
                                        )),
                                      ],
                                    ),
                                  ),
                                
                                // Product summary
                                if (_products.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.info_outline,
                                          color: AppTheme.primaryColor,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${_getProductsWithPopupsCount()} products need configuration, ${_getProductsWithVariantsCount()} have variants, ${_getProductsDirectAddCount()} can be added directly',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: AppTheme.primaryColor,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          // Products grid
                          Expanded(
                            child: GridView.builder(
                              padding: const EdgeInsets.all(16),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                childAspectRatio: 0.8,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                              ),
                              itemCount: _filteredProducts.length,
                              itemBuilder: (context, index) {
                                final product = _filteredProducts[index];
                                return ProductCard(
                                  product: product,
                                  onTap: () => _addToCart(product),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Right side - Cart
                    Expanded(
                      flex: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: Theme.of(context).dividerColor,
                              width: 1,
                            ),
                          ),
                        ),
                        child: Column(
                          children: [
                            // Cart header
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.shopping_cart,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Cart',
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${_cartItems.length} items',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Cart items
                            Expanded(
                              child: _cartItems.isEmpty
                                  ? Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.shopping_cart_outlined,
                                            size: 64,
                                            color: AppTheme.textSecondaryColor,
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'Cart is empty',
                                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              color: AppTheme.textSecondaryColor,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Add products to get started',
                                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                              color: AppTheme.textSecondaryColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.all(16),
                                      itemCount: _cartItems.length,
                                      itemBuilder: (context, index) {
                                        final item = _cartItems[index];
                                        return CartItemCard(
                                          item: item,
                                          onQuantityChanged: (quantity) => _updateQuantity(index, quantity),
                                          onRemove: () => _removeFromCart(index),
                                        );
                                      },
                                    ),
                            ),
                            // Cart summary
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                border: Border(
                                  top: BorderSide(
                                    color: Theme.of(context).dividerColor,
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Subtotal:',
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                      Text(
                                        '\$${_cartSubtotal.toStringAsFixed(2)}',
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Tax:',
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                      Text(
                                        '\$${_cartTaxAmount.toStringAsFixed(2)}',
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Total:',
                                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '\$${_cartTotal.toStringAsFixed(2)}',
                                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: _cartItems.isEmpty ? null : _clearCart,
                                          child: const Text('Clear'),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        flex: 2,
                                        child: ElevatedButton(
                                          onPressed: _cartItems.isEmpty ? null : _proceedToPayment,
                                          child: const Text('Pay'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

// Product card widget
class ProductCard extends StatelessWidget {
  final OdooProduct product;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  bool _willShowPopup(OdooProduct product) {
    // Check if product has real attributes (not empty arrays)
    bool hasRealAttributes = false;
    if (product.attributeLines != null && product.attributeLines!.isNotEmpty) {
      for (final attr in product.attributeLines!) {
        if (attr.productTemplateValueIds.isNotEmpty) {
          hasRealAttributes = true;
          break;
        }
      }
    }
    
    // Check if product has real variants (not empty arrays)
    bool hasRealVariants = false;
    if (product.variants != null && product.variants!.isNotEmpty) {
      hasRealVariants = true;
    }
    
    // Will show popup if has attributes but no variants, or if has variants
    return hasRealAttributes || hasRealVariants;
  }

  String _getActionText(OdooProduct product) {
    // Check if product has real attributes (not empty arrays)
    bool hasRealAttributes = false;
    if (product.attributeLines != null && product.attributeLines!.isNotEmpty) {
      for (final attr in product.attributeLines!) {
        if (attr.productTemplateValueIds.isNotEmpty) {
          hasRealAttributes = true;
          break;
        }
      }
    }
    
    // Check if product has real variants (not empty arrays)
    bool hasRealVariants = false;
    if (product.variants != null && product.variants!.isNotEmpty) {
      hasRealVariants = true;
    }
    
    if (hasRealAttributes && !hasRealVariants) {
      return 'Click to Configure';
    } else if (hasRealVariants) {
      return 'Click to Select Variant';
    } else {
      return 'Click to Add';
    }
  }

  Color _getActionColor(OdooProduct product) {
    // Check if product has real attributes (not empty arrays)
    bool hasRealAttributes = false;
    if (product.attributeLines != null && product.attributeLines!.isNotEmpty) {
      for (final attr in product.attributeLines!) {
        if (attr.productTemplateValueIds.isNotEmpty) {
          hasRealAttributes = true;
          break;
        }
      }
    }
    
    // Check if product has real variants (not empty arrays)
    bool hasRealVariants = false;
    if (product.variants != null && product.variants!.isNotEmpty) {
      hasRealVariants = true;
    }
    
    if (hasRealAttributes && !hasRealVariants) {
      return AppTheme.warningColor;
    } else if (hasRealVariants) {
      return AppTheme.primaryColor;
    } else {
      return Colors.green;
    }
  }

  Color _getActionTextColor(OdooProduct product) {
    // Check if product has real attributes (not empty arrays)
    bool hasRealAttributes = false;
    if (product.attributeLines != null && product.attributeLines!.isNotEmpty) {
      for (final attr in product.attributeLines!) {
        if (attr.productTemplateValueIds.isNotEmpty) {
          hasRealAttributes = true;
          break;
        }
      }
    }
    
    // Check if product has real variants (not empty arrays)
    bool hasRealVariants = false;
    if (product.variants != null && product.variants!.isNotEmpty) {
      hasRealVariants = true;
    }
    
    if (hasRealAttributes && !hasRealVariants) {
      return AppTheme.warningColor;
    } else if (hasRealVariants) {
      return AppTheme.primaryColor;
    } else {
      return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image
              Expanded(
                child: Center(
                  child: Stack(
                    children: [
                      product.image128 != null
                          ? Image.network(
                              product.image128!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Icon(
                                  Icons.image_not_supported,
                                  size: 48,
                                  color: AppTheme.textSecondaryColor,
                                );
                              },
                            )
                          : Icon(
                              Icons.inventory_2,
                              size: 48,
                              color: AppTheme.textSecondaryColor,
                            ),
                      // Variant indicator overlay
                      if (product.variants != null && product.variants!.isNotEmpty)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${product.variants!.length}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              
              // Product name
              Text(
                product.productDisplayName,
                style: Theme.of(context).textTheme.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              
              // Product price
              Text(
                '\$${product.listPrice.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
              
              // Configuration indicators
              if (product.needToConfigure && product.attributeLines != null && 
                  product.attributeLines!.any((attr) => attr.productTemplateValueIds.isNotEmpty)) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.warningColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Configure',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.warningColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              
              // Variant indicator
              if (product.variants != null && product.variants!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${product.variants!.length} Variants',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              
              if (product.isCombo) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Combo',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              
              // Stock quantity
              if (product.availableQuantity != null && product.availableQuantity! > 0) ...[
                const SizedBox(height: 4),
                Text(
                  'Stock: ${product.availableQuantity!.toStringAsFixed(0)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
              ],
              
              // Product attributes preview
              if (product.attributeLines != null && product.attributeLines!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  children: product.attributeLines!.take(2).map((attrLine) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppTheme.textSecondaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${attrLine.attributeName}: ${attrLine.productTemplateValueIds.take(2).map((v) => v.name).join(', ')}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondaryColor,
                          fontSize: 10,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              
              // Debug info (only in debug mode)
              if (kDebugMode) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Text(
                    'A:${product.attributeLines?.length ?? 0} V:${product.variants?.length ?? 0}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.blue,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              
              // Action indicator - shows what will happen when clicked
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _getActionColor(product),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: _getActionColor(product).withOpacity(0.7),
                  ),
                ),
                child: Text(
                  _getActionText(product),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _getActionTextColor(product),
                    fontWeight: FontWeight.w600,
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Cart item widget
class CartItemCard extends StatelessWidget {
  final CartItem item;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onRemove;

  const CartItemCard({
    super.key,
    required this.item,
    required this.onQuantityChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Product info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.product.productDisplayName,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${item.product.listPrice.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      
                      // Selected attributes
                      if (item.selectedAttributes != null && item.selectedAttributes!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          children: item.selectedAttributes!.entries.map((entry) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
                              ),
                              child: Text(
                                '${entry.key}: ${entry.value}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.primaryColor,
                                  fontSize: 11,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                
                // Quantity controls
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove),
                      onPressed: () => onQuantityChanged(item.quantity - 1),
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                    Text(
                      '${item.quantity}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () => onQuantityChanged(item.quantity + 1),
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                  ],
                ),
                
                // Remove button
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onRemove,
                  color: AppTheme.errorColor,
                ),
              ],
            ),
            
            // Tax information
            if (item.product.taxesIds != null && item.product.taxesIds!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.textSecondaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.receipt,
                      size: 16,
                      color: AppTheme.textSecondaryColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Taxes: ${item.product.taxesIds!.map((id) => 'ID $id').join(', ')}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Cart item model
class CartItem {
  final OdooProduct product;
  int quantity;
  Map<String, dynamic>? selectedAttributes;

  CartItem({
    required this.product,
    required this.quantity,
    this.selectedAttributes,
  });

  double get total => product.listPrice * quantity;
}

// Product Configuration Dialog
class ProductConfigurationDialog extends StatefulWidget {
  final OdooProduct product;
  final Function(OdooProduct, Map<String, dynamic>) onAddToCart;

  const ProductConfigurationDialog({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  State<ProductConfigurationDialog> createState() => _ProductConfigurationDialogState();
}

class _ProductConfigurationDialogState extends State<ProductConfigurationDialog> {
  final Map<String, dynamic> _selectedAttributes = {};
  OdooProductVariant? _selectedVariant;

  @override
  void initState() {
    super.initState();
    _initializeDefaultAttributes();
  }

  void _initializeDefaultAttributes() {
    if (widget.product.attributeLines != null) {
      for (final attributeLine in widget.product.attributeLines!) {
        if (attributeLine.productTemplateValueIds.isNotEmpty) {
          final firstValue = attributeLine.productTemplateValueIds.first;
          _selectedAttributes[attributeLine.attributeName] = firstValue.name;
        }
      }
    }
  }

  void _updateAttribute(String attributeName, String value) {
    setState(() {
      _selectedAttributes[attributeName] = value;
    });
    _findMatchingVariant();
  }

  void _findMatchingVariant() {
    if (widget.product.variants != null) {
      for (final variant in widget.product.variants!) {
        bool matches = true;
        if (variant.attributeValues != null) {
          for (final entry in _selectedAttributes.entries) {
            if (variant.attributeValues![entry.key] != entry.value) {
              matches = false;
              break;
            }
          }
        }
        if (matches) {
          setState(() {
            _selectedVariant = variant;
          });
          return;
        }
      }
    }
    setState(() {
      _selectedVariant = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 600,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                // Product image
                if (widget.product.image128 != null)
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      image: DecorationImage(
                        image: NetworkImage(widget.product.image128!),
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                else
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: AppTheme.textSecondaryColor.withOpacity(0.1),
                    ),
                    child: Icon(
                      Icons.inventory_2,
                      size: 40,
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                const SizedBox(width: 16),
                // Product info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.name,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${widget.product.listPrice.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (widget.product.defaultCode != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Code: ${widget.product.defaultCode}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondaryColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Attributes
            if (widget.product.attributeLines != null && widget.product.attributeLines!.isNotEmpty) ...[
              Text(
                'Configure Product',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              ...widget.product.attributeLines!.map((attributeLine) => 
                _buildAttributeSelector(attributeLine)
              ),
              const SizedBox(height: 16),
            ],

            // Selected variant info
            if (_selectedVariant != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selected Variant: ${_selectedVariant!.name}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (_selectedVariant!.listPrice != widget.product.listPrice) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Price: \$${_selectedVariant!.listPrice.toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: _selectedVariant != null || widget.product.attributeLines?.isEmpty == true
                      ? () {
                          final productToAdd = _selectedVariant != null 
                              ? _createProductFromVariant(_selectedVariant!)
                              : widget.product;
                          widget.onAddToCart(productToAdd, Map.from(_selectedAttributes));
                        }
                      : null,
                  child: const Text('Add to Cart'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttributeSelector(OdooProductAttributeLine attributeLine) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          attributeLine.attributeName,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: attributeLine.productTemplateValueIds.map((value) {
            final isSelected = _selectedAttributes[attributeLine.attributeName] == value.name;
            return FilterChip(
              label: Text(value.name),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  _updateAttribute(attributeLine.attributeName, value.name);
                }
              },
              backgroundColor: value.excluded 
                  ? AppTheme.errorColor.withOpacity(0.1)
                  : null,
              labelStyle: TextStyle(
                color: value.excluded 
                    ? AppTheme.errorColor
                    : null,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  OdooProduct _createProductFromVariant(OdooProductVariant variant) {
    return OdooProduct(
      id: variant.id,
      name: variant.name,
      barcode: variant.barcode,
      defaultCode: widget.product.defaultCode,
      listPrice: variant.listPrice,
      taxesIds: widget.product.taxesIds,
      availableQuantity: widget.product.availableQuantity,
      uomId: widget.product.uomId,
      image128: variant.image128 ?? widget.product.image128,
      categoryId: widget.product.categoryId,
      type: widget.product.type,
      productTemplateId: widget.product.productTemplateId,
      attributeLines: widget.product.attributeLines,
      variants: widget.product.variants,
      isConfigurable: false, // This variant is already configured
      needToConfigure: false,
      isCombo: widget.product.isCombo,
      comboIds: widget.product.comboIds,
      tracking: widget.product.tracking,
      standardPrice: variant.standardPrice,
      active: variant.active,
      availableInPos: widget.product.availableInPos,
      posCategoryIds: widget.product.posCategoryIds,
      displayName: variant.name,
      completeName: variant.name,
    );
  }
}

// Variant Selection Dialog
class VariantSelectionDialog extends StatefulWidget {
  final OdooProduct product;
  final Function(OdooProduct) onAddToCart;

  const VariantSelectionDialog({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  State<VariantSelectionDialog> createState() => _VariantSelectionDialogState();
}

class _VariantSelectionDialogState extends State<VariantSelectionDialog> {
  OdooProductVariant? _selectedVariant;

  @override
  void initState() {
    super.initState();
    // Select first variant by default if available
    if (widget.product.variants != null && widget.product.variants!.isNotEmpty) {
      _selectedVariant = widget.product.variants!.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 700,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                // Product image
                if (widget.product.image128 != null)
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      image: DecorationImage(
                        image: NetworkImage(widget.product.image128!),
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                else
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: AppTheme.textSecondaryColor.withOpacity(0.1),
                    ),
                    child: Icon(
                      Icons.inventory_2,
                      size: 40,
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                const SizedBox(width: 16),
                // Product info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Variant',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.product.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.textSecondaryColor,
                        ),
                      ),
                      if (widget.product.defaultCode != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Code: ${widget.product.defaultCode}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondaryColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Variants Grid
            Text(
              'Available Variants',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            
            if (widget.product.variants != null) ...[
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 1.2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: widget.product.variants!.length,
                itemBuilder: (context, index) {
                  final variant = widget.product.variants![index];
                  final isSelected = _selectedVariant?.id == variant.id;
                  
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedVariant = variant;
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected 
                              ? AppTheme.primaryColor 
                              : AppTheme.textSecondaryColor.withOpacity(0.3),
                          width: isSelected ? 2 : 1,
                        ),
                        color: isSelected 
                            ? AppTheme.primaryColor.withOpacity(0.1)
                            : Colors.white,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Variant image
                          if (variant.image128 != null)
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                image: DecorationImage(
                                  image: NetworkImage(variant.image128!),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            )
                          else
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: AppTheme.textSecondaryColor.withOpacity(0.1),
                              ),
                              child: Icon(
                                Icons.inventory_2,
                                size: 30,
                                color: AppTheme.textSecondaryColor,
                              ),
                            ),
                          const SizedBox(height: 8),
                          
                          // Variant name
                          Text(
                            variant.name,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isSelected ? AppTheme.primaryColor : null,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          
                          // Variant price
                          Text(
                            '\$${variant.listPrice.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          
                          // Selection indicator
                          if (isSelected) ...[
                            const SizedBox(height: 8),
                            Icon(
                              Icons.check_circle,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'No variants available',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                ),
              ),
            ],
            
            const SizedBox(height: 24),
            
            // Selected variant info
            if (_selectedVariant != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selected: ${_selectedVariant!.name}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Price: \$${_selectedVariant!.listPrice.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (_selectedVariant!.barcode != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Barcode: ${_selectedVariant!.barcode}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.textSecondaryColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: _selectedVariant != null
                      ? () {
                          final variantProduct = _createProductFromVariant(_selectedVariant!);
                          widget.onAddToCart(variantProduct);
                        }
                      : null,
                  child: const Text('Add to Cart'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  OdooProduct _createProductFromVariant(OdooProductVariant variant) {
    return OdooProduct(
      id: variant.id,
      name: variant.name,
      barcode: variant.barcode,
      defaultCode: widget.product.defaultCode,
      listPrice: variant.listPrice,
      taxesIds: widget.product.taxesIds,
      availableQuantity: widget.product.availableQuantity,
      uomId: widget.product.uomId,
      image128: variant.image128 ?? widget.product.image128,
      categoryId: widget.product.categoryId,
      type: widget.product.type,
      productTemplateId: widget.product.productTemplateId,
      attributeLines: widget.product.attributeLines,
      variants: widget.product.variants,
      isConfigurable: false, // This variant is already configured
      needToConfigure: false,
      isCombo: widget.product.isCombo,
      comboIds: widget.product.comboIds,
      tracking: widget.product.tracking,
      standardPrice: variant.standardPrice,
      active: variant.active,
      availableInPos: widget.product.availableInPos,
      posCategoryIds: widget.product.posCategoryIds,
      displayName: variant.name,
      completeName: variant.name,
    );
  }
}

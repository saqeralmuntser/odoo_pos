import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:odoo_pos/core/models/odoo_models.dart';

class OdooService {
  static final OdooService _instance = OdooService._internal();
  factory OdooService() => _instance;
  OdooService._internal();

  late String _baseUrl;
  late String _database;
  String? _sessionId;
  int? _userId;
  
  // Getters
  String get baseUrl => _baseUrl;
  String get database => _database;
  String? get sessionId => _sessionId;
  int? get userId => _userId;
  bool get isAuthenticated => _sessionId != null && _userId != null;

  // Initialize service
  void initialize(String baseUrl, String database) {
    _baseUrl = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    _database = database;
    _sessionId = null;
    _userId = null;
  }

  // Authenticate user
  Future<OdooAuthResult> authenticate(String username, String password) async {
    try {
      final url = Uri.parse('${_baseUrl}web/session/authenticate');
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'jsonrpc': '2.0',
          'method': 'call',
          'params': {
            'db': _database,
            'login': username,
            'password': password,
          },
          'id': 1,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['error'] != null) {
          return OdooAuthResult(
            success: false,
            error: data['error']['data']['message'] ?? 'Authentication failed',
          );
        }

        final result = data['result'];
        if (result['uid'] != null) {
          _userId = result['uid'];
          _sessionId = _extractSessionId(response.headers);
          
          return OdooAuthResult(
            success: true,
            userId: _userId!,
            sessionId: _sessionId!,
          );
        }
      }

      return OdooAuthResult(
        success: false,
        error: 'Failed to authenticate. Status: ${response.statusCode}',
      );
    } catch (e) {
      return OdooAuthResult(
        success: false,
        error: 'Network error: ${e.toString()}',
      );
    }
  }

  // Extract session ID from response headers
  String? _extractSessionId(Map<String, String> headers) {
    final cookies = headers['set-cookie'];
    if (cookies != null) {
      final sessionMatch = RegExp(r'session_id=([^;]+)').firstMatch(cookies);
      if (sessionMatch != null) {
        return sessionMatch.group(1);
      }
    }
    return null;
  }

  // Execute Odoo method
  Future<OdooApiResult> executeMethod(
    String model,
    String method,
    List<dynamic> args, {
    Map<String, dynamic>? kwargs,
  }) async {
    if (!isAuthenticated) {
      return OdooApiResult(
        success: false,
        error: 'Not authenticated',
      );
    }

    try {
      final url = Uri.parse('${_baseUrl}web/dataset/call_kw');
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Cookie': 'session_id=$_sessionId',
        },
        body: jsonEncode({
          'jsonrpc': '2.0',
          'method': 'call',
          'params': {
            'model': model,
            'method': method,
            'args': args,
            'kwargs': kwargs ?? {},
          },
          'id': 1,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['error'] != null) {
          return OdooApiResult(
            success: false,
            error: data['error']['data']['message'] ?? 'API call failed',
          );
        }

        // Debug logging for product data
        if (data['result'] != null && data['result'] is List) {
          print('OdooService: Received ${data['result'].length} records');
          if (data['result'].isNotEmpty) {
            print('OdooService: First record sample: ${data['result'][0]}');
          }
        }

        return OdooApiResult(
          success: true,
          data: data['result'],
        );
      }

      return OdooApiResult(
        success: false,
        error: 'HTTP error: ${response.statusCode}',
      );
    } catch (e) {
      return OdooApiResult(
        success: false,
        error: 'Network error: ${e.toString()}',
      );
    }
  }

  // Search records
  Future<OdooApiResult> searchRead(
    String model,
    List<List<dynamic>> domain, {
    List<String>? fields,
    int? limit,
    int? offset,
    String? order,
  }) async {
    final kwargs = <String, dynamic>{
      'domain': domain,
    };
    
    if (fields != null) kwargs['fields'] = fields;
    if (limit != null) kwargs['limit'] = limit;
    if (offset != null) kwargs['offset'] = offset;
    if (order != null) kwargs['order'] = order;

    return await executeMethod(model, 'search_read', [], kwargs: kwargs);
  }

  // Create record
  Future<OdooApiResult> create(String model, Map<String, dynamic> values) async {
    return await executeMethod(model, 'create', [values]);
  }

  // Update record
  Future<OdooApiResult> write(String model, int id, Map<String, dynamic> values) async {
    return await executeMethod(model, 'write', [[id], values]);
  }

  // Delete record
  Future<OdooApiResult> unlink(String model, List<int> ids) async {
    return await executeMethod(model, 'unlink', [ids]);
  }

  // Get POS configurations
  Future<OdooApiResult> getPosConfigurations() async {
    return await searchRead(
      'pos.config',
      [], // Remove active filter as it might not exist in Odoo 18
      fields: ['name', 'id'],
    );
  }

  // Get products
  Future<OdooApiResult> getProducts({
    List<String>? fields,
    int? limit,
    int? offset,
  }) async {
    try {
      // Start with basic fields that should always exist
      final basicFields = [
        'name',
        'barcode',
        'default_code',
        'list_price',
        'type',
        'taxes_id',
        'qty_available',
        'uom_id',
        'image_128',
        'categ_id',
      ];

      // Test enhanced fields individually to see which ones exist
      final enhancedFields = [
        'product_tmpl_id',
        'attribute_line_ids',
        'standard_price',
        'active',
        'available_in_pos',
        'pos_categ_ids',
        'display_name',
        'tracking',
        'combo_ids',
      ];

      final validEnhancedFields = <String>[];
      
      // Test each enhanced field individually
      for (final field in enhancedFields) {
        try {
          final testResult = await searchRead(
            'product.product',
            [],
            fields: [field],
            limit: 1,
          );
          if (testResult.success) {
            validEnhancedFields.add(field);
            print('OdooService: Field "$field" is available');
          } else {
            print('OdooService: Field "$field" failed: ${testResult.error}');
          }
        } catch (e) {
          print('OdooService: Field "$field" exception: $e');
        }
      }

      final defaultFields = [...basicFields, ...validEnhancedFields];
      print('OdooService: Using fields: $defaultFields');
      
      // Try different filters to find products
      List<List<dynamic>> domain = [['type', '=', 'product']];
      
      var result = await searchRead(
        'product.product',
        domain,
        fields: fields ?? defaultFields,
        limit: limit,
        offset: offset,
        order: 'name',
      );

      // If no products found with 'product' type, try 'consu' (consumable)
      if (result.success && result.data is List && result.data.isEmpty) {
        print('OdooService: No products found with type "product", trying "consu"...');
        domain = [['type', '=', 'consu']];
        result = await searchRead(
          'product.product',
          domain,
          fields: fields ?? defaultFields,
          limit: limit,
          offset: offset,
          order: 'name',
        );
      }

      // If still no products, try without type filter
      if (result.success && result.data is List && result.data.isEmpty) {
        print('OdooService: No products found with type filters, trying without filter...');
        result = await searchRead(
          'product.product',
          [],
          fields: fields ?? defaultFields,
          limit: limit,
          offset: offset,
          order: 'name',
        );
      }

      if (result.success) {
        print('OdooService: Successfully fetched ${result.data is List ? result.data.length : 0} products');
        if (result.data is List && result.data.isNotEmpty) {
          print('OdooService: First product sample: ${result.data[0]}');
        }
      } else {
        print('OdooService: Failed to fetch products: ${result.error}');
      }

      return result;
    } catch (e) {
      print('OdooService: Exception while fetching products: $e');
      return OdooApiResult(
        success: false,
        error: 'Exception: ${e.toString()}',
      );
    }
  }

  // Get product attributes and variants
  Future<OdooApiResult> getProductAttributes(int productTemplateId) async {
    try {
      print('OdooService: Fetching product attributes for template $productTemplateId...');
      
      // We need to fetch the attribute name to make the popups work
      final validFields = ['id', 'attribute_id'];
      print('OdooService: Using attribute fields: $validFields');

      final result = await searchRead(
        'product.template.attribute.line',
        [['product_tmpl_id', '=', productTemplateId]],
        fields: validFields,
      );

      if (result.success) {
        print('OdooService: Successfully fetched ${result.data is List ? result.data.length : 0} attribute lines');
      } else {
        print('OdooService: Failed to fetch product attributes: ${result.error}');
      }

      return result;
    } catch (e) {
      print('OdooService: Exception while fetching product attributes: $e');
      return OdooApiResult(
        success: false,
        error: 'Exception: ${e.toString()}',
      );
    }
  }

  // Get product attribute values
  Future<OdooApiResult> getProductAttributeValues(List<int> attributeValueIds) async {
    try {
      print('OdooService: Fetching product attribute values: $attributeValueIds...');
      
      // Use only basic fields that should exist
      final validFields = ['id', 'name'];
      print('OdooService: Using attribute value fields: $validFields');

      final result = await searchRead(
        'product.template.attribute.value',
        [['id', 'in', attributeValueIds]],
        fields: validFields,
      );

      if (result.success) {
        print('OdooService: Successfully fetched ${result.data is List ? result.data.length : 0} attribute values');
      } else {
        print('OdooService: Failed to fetch product attribute values: ${result.error}');
      }

      return result;
    } catch (e) {
      print('OdooService: Exception while fetching product attribute values: $e');
      return OdooApiResult(
        success: false,
        error: 'Exception: ${e.toString()}',
      );
    }
  }

  // Get product variants
  Future<OdooApiResult> getProductVariants(int productTemplateId) async {
    try {
      print('OdooService: Fetching product variants for template $productTemplateId...');
      
      // Use only basic fields that should exist
      final validFields = ['id', 'name', 'barcode', 'list_price'];
      print('OdooService: Using variant fields: $validFields');

      final result = await searchRead(
        'product.product',
        [['product_tmpl_id', '=', productTemplateId]],
        fields: validFields,
      );

      if (result.success) {
        print('OdooService: Successfully fetched ${result.data is List ? result.data.length : 0} variants');
      } else {
        print('OdooService: Failed to fetch product variants: ${result.error}');
      }

      return result;
    } catch (e) {
      print('OdooService: Exception while fetching product variants: $e');
      return OdooApiResult(
        success: false,
        error: 'Exception: ${e.toString()}',
      );
    }
  }

  // Get enhanced product categories with images and hierarchy
  Future<OdooApiResult> getProductCategories() async {
    try {
      print('OdooService: Fetching enhanced product categories...');
      
      // Test fields individually to see which ones exist
      final basicFields = ['name', 'parent_id', 'complete_name'];
      final enhancedFields = ['image_128', 'child_ids'];
      
      final validFields = <String>[...basicFields];
      
      for (final field in enhancedFields) {
        try {
          final testResult = await searchRead(
            'product.category',
            [],
            fields: [field],
            limit: 1,
          );
          if (testResult.success) {
            validFields.add(field);
            print('OdooService: Category field "$field" is available');
          } else {
            print('OdooService: Category field "$field" failed: ${testResult.error}');
          }
        } catch (e) {
          print('OdooService: Category field "$field" exception: $e');
        }
      }
      
      print('OdooService: Using category fields: $validFields');
      
      final result = await searchRead(
        'product.category',
        [], // Remove the active filter since it doesn't exist
        fields: validFields,
        order: 'name',
      );

      if (result.success) {
        print('OdooService: Successfully fetched ${result.data is List ? result.data.length : 0} categories');
        if (result.data is List && result.data.isNotEmpty) {
          print('OdooService: First category sample: ${result.data[0]}');
        }
      } else {
        print('OdooService: Failed to fetch categories: ${result.error}');
      }

      return result;
    } catch (e) {
      print('OdooService: Exception while fetching categories: $e');
      return OdooApiResult(
        success: false,
        error: 'Exception: ${e.toString()}',
      );
    }
  }

  // Get enhanced taxes with additional fields
  Future<OdooApiResult> getTaxes() async {
    try {
      print('OdooService: Fetching enhanced taxes...');
      
      // Test fields individually to see which ones exist
      final basicFields = ['name', 'amount', 'price_include', 'amount_type'];
      final enhancedFields = ['active', 'description', 'repartition_line_ids'];
      
      final validFields = <String>[...basicFields];
      
      for (final field in enhancedFields) {
        try {
          final testResult = await searchRead(
            'account.tax',
            [],
            fields: [field],
            limit: 1,
          );
          if (testResult.success) {
            validFields.add(field);
            print('OdooService: Tax field "$field" is available');
          } else {
            print('OdooService: Tax field "$field" failed: ${testResult.error}');
          }
        } catch (e) {
          print('OdooService: Tax field "$field" exception: $e');
        }
      }
      
      print('OdooService: Using tax fields: $validFields');
      
      final result = await searchRead(
        'account.tax',
        [], // Remove filters that might not exist
        fields: validFields,
      );

      if (result.success) {
        print('OdooService: Successfully fetched ${result.data is List ? result.data.length : 0} taxes');
      } else {
        print('OdooService: Failed to fetch taxes: ${result.error}');
      }

      return result;
    } catch (e) {
      print('OdooService: Exception while fetching taxes: $e');
      return OdooApiResult(
        success: false,
        error: 'Exception: ${e.toString()}',
      );
    }
  }

  // Get complete product data including attributes and variants
  Future<OdooApiResult> getCompleteProductData({
    List<String>? fields,
    int? limit,
    int? offset,
  }) async {
    try {
      print('OdooService: Fetching complete product data...');
      
      // First get basic products
      final productsResult = await getProducts(
        fields: fields,
        limit: limit,
        offset: offset,
      );

      if (!productsResult.success) {
        return productsResult;
      }

      // If we have products, try to fetch additional data for configurable products
      if (productsResult.data is List && productsResult.data.isNotEmpty) {
        final products = productsResult.data as List;
        final configurableProducts = products.where((p) => 
          p['product_tmpl_id'] != null && p['product_tmpl_id'] != false
        ).toList();

        print('OdooService: Found ${configurableProducts.length} configurable products');

        // For each configurable product, fetch attributes and variants
        for (final product in configurableProducts) {
          final templateId = product['product_tmpl_id'] is List 
              ? product['product_tmpl_id'][0] 
              : product['product_tmpl_id'];

          if (templateId != null) {
            try {
              // Fetch attributes
              final attributesResult = await getProductAttributes(templateId);
              if (attributesResult.success && attributesResult.data is List) {
                // For each attribute line, we need to fetch the actual attribute name and values
                final enhancedAttributeLines = <Map<String, dynamic>>[];
                for (final attrLine in attributesResult.data) {
                  if (attrLine['attribute_id'] != null && attrLine['attribute_id'] != false) {
                    final attributeId = attrLine['attribute_id'] is List 
                        ? attrLine['attribute_id'][0] 
                        : attrLine['attribute_id'];
                    
                    // Fetch the attribute name
                    final attributeResult = await searchRead(
                      'product.attribute',
                      [['id', '=', attributeId]],
                      fields: ['name'],
                      limit: 1,
                    );
                    
                    if (attributeResult.success && attributeResult.data is List && attributeResult.data.isNotEmpty) {
                      final attributeName = attributeResult.data[0]['name'] ?? 'Unknown';
                      
                      // Fetch attribute values for this attribute
                      final attributeValuesResult = await searchRead(
                        'product.attribute.value',
                        [['attribute_id', '=', attributeId]],
                        fields: ['id', 'name'],
                      );
                      
                      final attributeValues = <Map<String, dynamic>>[];
                      if (attributeValuesResult.success && attributeValuesResult.data is List) {
                        for (final value in attributeValuesResult.data) {
                          attributeValues.add({
                            'id': value['id'],
                            'name': value['name'],
                            'excluded': false, // Default to not excluded
                          });
                        }
                      }
                      
                      enhancedAttributeLines.add({
                        'id': attrLine['id'],
                        'attribute_id': attributeId,
                        'attribute_name': attributeName,
                        'product_template_value_ids': attributeValues,
                      });
                    }
                  }
                }
                
                // Store the enhanced attribute line data
                product['attribute_line_ids'] = enhancedAttributeLines;
              }

              // Fetch variants
              final variantsResult = await getProductVariants(templateId);
              if (variantsResult.success && variantsResult.data is List) {
                // For each variant, we need to fetch its attribute values
                final enhancedVariants = <Map<String, dynamic>>[];
                for (final variant in variantsResult.data) {
                  // Fetch variant attribute values
                  final variantAttributeValuesResult = await searchRead(
                    'product.product.attribute.value',
                    [['product_id', '=', variant['id']]],
                    fields: ['attribute_id', 'product_attribute_value_id'],
                  );
                  
                  final attributeValues = <String, String>{};
                  if (variantAttributeValuesResult.success && variantAttributeValuesResult.data is List) {
                    for (final attrValue in variantAttributeValuesResult.data) {
                      final attributeId = attrValue['attribute_id'] is List 
                          ? attrValue['attribute_id'][0] 
                          : attrValue['attribute_id'];
                      final valueId = attrValue['product_attribute_value_id'] is List 
                          ? attrValue['product_attribute_value_id'][0] 
                          : attrValue['product_attribute_value_id'];
                      
                      // Get attribute name
                      final attrNameResult = await searchRead(
                        'product.attribute',
                        [['id', '=', attributeId]],
                        fields: ['name'],
                        limit: 1,
                      );
                      
                      // Get value name
                      final valueNameResult = await searchRead(
                        'product.attribute.value',
                        [['id', '=', valueId]],
                        fields: ['name'],
                        limit: 1,
                      );
                      
                      if (attrNameResult.success && valueNameResult.success && 
                          attrNameResult.data is List && valueNameResult.data is List &&
                          attrNameResult.data.isNotEmpty && valueNameResult.data.isNotEmpty) {
                        final attrName = attrNameResult.data[0]['name'] ?? 'Unknown';
                        final valueName = valueNameResult.data[0]['name'] ?? 'Unknown';
                        attributeValues[attrName] = valueName;
                      }
                    }
                  }
                  
                  // Create enhanced variant with attribute values
                  final enhancedVariant = Map<String, dynamic>.from(variant);
                  enhancedVariant['attribute_values'] = attributeValues;
                  enhancedVariants.add(enhancedVariant);
                }
                
                // Store the enhanced variant data
                product['variants'] = enhancedVariants;
              }
            } catch (e) {
              print('OdooService: Error fetching additional data for product ${product['id']}: $e');
            }
          }
        }
      }

      return productsResult;
    } catch (e) {
      print('OdooService: Exception while fetching complete product data: $e');
      return OdooApiResult(
        success: false,
        error: 'Exception: ${e.toString()}',
      );
    }
  }

  // Get POS data (products and categories) - Enhanced version
  Future<Map<String, OdooApiResult>> getPosData() async {
    try {
      print('OdooService: Fetching enhanced POS data (products and categories)...');
      
      // Fetch both enhanced products and categories concurrently
      final results = await Future.wait([
        getCompleteProductData(),
        getProductCategories(),
        getTaxes(),
      ]);

      final productsResult = results[0];
      final categoriesResult = results[1];
      final taxesResult = results[2];

      print('OdooService: Enhanced POS data fetch completed:');
      print('  - Products: ${productsResult.success ? "Success" : "Failed"}');
      print('  - Categories: ${categoriesResult.success ? "Success" : "Failed"}');
      print('  - Taxes: ${taxesResult.success ? "Success" : "Failed"}');

      return {
        'products': productsResult,
        'categories': categoriesResult,
        'taxes': taxesResult,
      };
    } catch (e) {
      print('OdooService: Exception while fetching enhanced POS data: $e');
      return {
        'products': OdooApiResult(success: false, error: 'Exception: ${e.toString()}'),
        'categories': OdooApiResult(success: false, error: 'Exception: ${e.toString()}'),
        'taxes': OdooApiResult(success: false, error: 'Exception: ${e.toString()}'),
      };
    }
  }

  // Get customers
  Future<OdooApiResult> getCustomers({
    String? search,
    int? limit,
  }) async {
    List<List<dynamic>> domain = []; // Remove the active filter
    
    if (search != null && search.isNotEmpty) {
      domain.addAll([
        ['|', 'name', 'ilike', search],
        ['|', 'email', 'ilike', search],
        ['|', 'phone', 'ilike', search],
      ]);
    }

    return await searchRead(
      'res.partner',
      domain,
      fields: ['name', 'email', 'phone', 'street', 'city', 'country_id'],
      limit: limit ?? 50,
      order: 'name',
    );
  }

  // Logout
  void logout() {
    _sessionId = null;
    _userId = null;
  }

  // Check if service is initialized
  bool get isInitialized => _baseUrl.isNotEmpty && _database.isNotEmpty;

  // Get debug info
  Map<String, dynamic> get debugInfo => {
    'baseUrl': _baseUrl,
    'database': _database,
    'sessionId': _sessionId,
    'userId': _userId,
    'isAuthenticated': isAuthenticated,
    'isInitialized': isInitialized,
  };

  // Debug method to test API calls
  Future<void> debugApiCall(String model, List<String> fields) async {
    try {
      print('OdooService: Debug API call to $model with fields: $fields');
      
      final result = await searchRead(
        model,
        [],
        fields: fields,
        limit: 5,
      );

      if (result.success) {
        print('OdooService: Debug call successful');
        print('OdooService: Result type: ${result.data.runtimeType}');
        if (result.data is List) {
          print('OdooService: Result length: ${result.data.length}');
          if (result.data.isNotEmpty) {
            print('OdooService: First record: ${result.data[0]}');
          }
        } else {
          print('OdooService: Result data: ${result.data}');
        }
      } else {
        print('OdooService: Debug call failed: ${result.error}');
      }
    } catch (e) {
      print('OdooService: Debug call exception: $e');
    }
  }

  // Debug method to test different product filters
  Future<void> debugProductFilters() async {
    print('OdooService: Testing different product filters...');
    
    // Test 1: No filter (all products)
    print('\n--- Test 1: No filter ---');
    await debugApiCall('product.product', ['name', 'type', 'sale_ok', 'active']);
    
    // Test 2: All product types
    print('\n--- Test 2: All product types ---');
    await debugApiCall('product.product', ['name', 'type']);
    
    // Test 3: Just consumable products
    print('\n--- Test 3: Consumable products ---');
    final consumableResult = await searchRead(
      'product.product',
      [['type', '=', 'consu']],
      fields: ['name', 'type'],
      limit: 5,
    );
    if (consumableResult.success) {
      print('Consumable products: ${consumableResult.data is List ? consumableResult.data.length : 0}');
    }
    
    // Test 4: Just service products
    print('\n--- Test 4: Service products ---');
    final serviceResult = await searchRead(
      'product.product',
      [['type', '=', 'service']],
      fields: ['name', 'type'],
      limit: 5,
    );
    if (serviceResult.success) {
      print('Service products: ${serviceResult.data is List ? serviceResult.data.length : 0}');
    }
    
    // Test 5: Check if sale_ok field exists
    print('\n--- Test 5: Check sale_ok field ---');
    await debugApiCall('product.product', ['name', 'sale_ok']);
  }

  // Debug method to test available fields for different models
  Future<void> debugAvailableFields() async {
    print('OdooService: Testing available fields for different models...');
    
    // Test product.product fields
    print('\n--- Testing product.product fields ---');
    final productFields = [
      'name', 'barcode', 'default_code', 'list_price', 'type', 'taxes_id',
      'qty_available', 'uom_id', 'image_128', 'categ_id', 'product_tmpl_id',
      'attribute_line_ids', 'standard_price', 'active', 'available_in_pos',
      'pos_categ_ids', 'display_name', 'tracking', 'combo_ids'
    ];
    
    for (final field in productFields) {
      try {
        final result = await searchRead(
          'product.product',
          [],
          fields: [field],
          limit: 1,
        );
        if (result.success) {
          print('✓ Field "$field" is available');
        } else {
          print('✗ Field "$field" failed: ${result.error}');
        }
      } catch (e) {
        print('✗ Field "$field" exception: $e');
      }
    }
    
    // Test product.category fields
    print('\n--- Testing product.category fields ---');
    final categoryFields = ['name', 'parent_id', 'complete_name', 'image_128', 'child_ids'];
    
    for (final field in categoryFields) {
      try {
        final result = await searchRead(
          'product.category',
          [],
          fields: [field],
          limit: 1,
        );
        if (result.success) {
          print('✓ Field "$field" is available');
        } else {
          print('✗ Field "$field" failed: ${result.error}');
        }
      } catch (e) {
        print('✗ Field "$field" exception: $e');
      }
    }
    
    // Test account.tax fields
    print('\n--- Testing account.tax fields ---');
    final taxFields = ['name', 'amount', 'price_include', 'amount_type', 'active', 'description', 'repartition_line_ids'];
    
    for (final field in taxFields) {
      try {
        final result = await searchRead(
          'account.tax',
          [],
          fields: [field],
          limit: 1,
        );
        if (result.success) {
          print('✓ Field "$field" is available');
        } else {
          print('✗ Field "$field" failed: ${result.error}');
        }
      } catch (e) {
        print('✗ Field "$field" exception: $e');
      }
    }
  }
}

// Result classes
class OdooAuthResult {
  final bool success;
  final String? error;
  final int? userId;
  final String? sessionId;

  OdooAuthResult({
    required this.success,
    this.error,
    this.userId,
    this.sessionId,
  });
}

class OdooApiResult {
  final bool success;
  final String? error;
  final dynamic data;

  OdooApiResult({
    required this.success,
    this.error,
    this.data,
  });
}

// Odoo POS Models

// Product model
class OdooProduct {
  final int id;
  final String name;
  final String? barcode;
  final String? defaultCode;
  final double listPrice;
  final List<int>? taxesIds;
  final double? availableQuantity;
  final int? uomId;
  final String? image128;
  final int? categoryId;
  final String type;
  // Enhanced fields for attributes and variants
  final int? productTemplateId;
  final List<OdooProductAttributeLine>? attributeLines;
  final List<OdooProductVariant>? variants;
  final bool isConfigurable;
  final bool needToConfigure;
  final bool isCombo;
  final List<int>? comboIds;
  final String? tracking;
  final double? standardPrice;
  final bool active;
  final bool availableInPos;
  final List<int>? posCategoryIds;
  final String? displayName;
  final String? completeName;

  OdooProduct({
    required this.id,
    required this.name,
    this.barcode,
    this.defaultCode,
    required this.listPrice,
    this.taxesIds,
    this.availableQuantity,
    this.uomId,
    this.image128,
    this.categoryId,
    required this.type,
    this.productTemplateId,
    this.attributeLines,
    this.variants,
    this.isConfigurable = false,
    this.needToConfigure = false,
    this.isCombo = false,
    this.comboIds,
    this.tracking,
    this.standardPrice,
    this.active = true,
    this.availableInPos = true,
    this.posCategoryIds,
    this.displayName,
    this.completeName,
  });

  factory OdooProduct.fromJson(Map<String, dynamic> json) {
    return OdooProduct(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      name: json['name'] != null && json['name'] != false ? json['name'] as String : '',
      barcode: json['barcode'] != null && json['barcode'] != false ? json['barcode'] as String : null,
      defaultCode: json['default_code'] != null && json['default_code'] != false ? json['default_code'] as String : null,
      listPrice: json['list_price'] != null && json['list_price'] != false
          ? (json['list_price'] is num ? json['list_price'].toDouble() : 0.0)
          : 0.0,
      taxesIds: json['taxes_id'] != null && json['taxes_id'] != false
          ? (json['taxes_id'] is List 
              ? List<int>.from(json['taxes_id']) 
              : [json['taxes_id'] as int])
          : null,
      availableQuantity: json['qty_available'] != null && json['qty_available'] != false
          ? (json['qty_available'] is num ? json['qty_available'].toDouble() : 0.0)
          : null,
      uomId: json['uom_id'] != null && json['uom_id'] != false
          ? (json['uom_id'] is List ? json['uom_id'][0] : json['uom_id'] as int)
          : null,
      image128: json['image_128'] != null && json['image_128'] != false ? json['image_128'] as String : null,
      categoryId: json['categ_id'] != null && json['categ_id'] != false
          ? (json['categ_id'] is List ? json['categ_id'][0] : json['categ_id'] as int)
          : null,
      type: json['type'] != null && json['type'] != false ? json['type'] as String : 'product',
      productTemplateId: json['product_tmpl_id'] != null && json['product_tmpl_id'] != false
          ? (json['product_tmpl_id'] is List ? json['product_tmpl_id'][0] : json['product_tmpl_id'] as int)
          : null,
      attributeLines: json['attribute_line_ids'] != null && json['attribute_line_ids'] != false && json['attribute_line_ids'] is List
          ? (json['attribute_line_ids'] as List).map((line) {
              // Handle both cases: list of IDs or list of maps
              if (line is int) {
                // This is just an ID, create a minimal attribute line
                return OdooProductAttributeLine(
                  id: line,
                  attributeId: 0,
                  attributeName: '',
                  productTemplateValueIds: [],
                );
              } else if (line is Map<String, dynamic>) {
                // This is a map with actual data
                return OdooProductAttributeLine.fromJson(line);
              } else {
                // Fallback for unexpected types
                return OdooProductAttributeLine(
                  id: 0,
                  attributeId: 0,
                  attributeName: '',
                  productTemplateValueIds: [],
                );
              }
            }).toList()
          : null,
      variants: json['variants'] != null && json['variants'] != false
          ? (json['variants'] as List).map((variant) => OdooProductVariant.fromJson(variant)).toList()
          : null,
      isConfigurable: json['attribute_line_ids'] != null && json['attribute_line_ids'] != false && 
                      (json['attribute_line_ids'] as List).isNotEmpty,
      needToConfigure: json['attribute_line_ids'] != null && json['attribute_line_ids'] != false && 
                       (json['attribute_line_ids'] as List).isNotEmpty && 
                       (json['variants'] == null || json['variants'] == false || 
                        (json['variants'] as List).isEmpty),
      isCombo: json['combo_ids'] != null && json['combo_ids'] != false && 
                (json['combo_ids'] is List ? (json['combo_ids'] as List).isNotEmpty : false),
      comboIds: json['combo_ids'] != null && json['combo_ids'] != false
          ? (json['combo_ids'] is List ? List<int>.from(json['combo_ids']) : [json['combo_ids'] as int])
          : null,
      tracking: json['tracking'] != null && json['tracking'] != false ? json['tracking'] as String : null,
      standardPrice: json['standard_price'] != null && json['standard_price'] != false
          ? (json['standard_price'] is num ? json['standard_price'].toDouble() : 0.0)
          : null,
      active: json['active'] ?? true,
      availableInPos: json['available_in_pos'] ?? true,
      posCategoryIds: json['pos_categ_ids'] != null && json['pos_categ_ids'] != false
          ? (json['pos_categ_ids'] is List ? List<int>.from(json['pos_categ_ids']) : [json['pos_categ_ids'] as int])
          : null,
      displayName: json['display_name'] != null && json['display_name'] != false ? json['display_name'] as String : null,
      completeName: null, // This field doesn't exist in the user's Odoo instance
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'default_code': defaultCode,
      'list_price': listPrice,
      'taxes_id': taxesIds,
      'qty_available': availableQuantity,
      'uom_id': uomId,
      'image_128': image128,
      'categ_id': categoryId,
      'type': type,
      'product_tmpl_id': productTemplateId,
      'attribute_line_ids': attributeLines?.map((line) => line.toJson()).toList(),
      'variants': variants?.map((variant) => variant.toJson()).toList(),
      'is_configurable': isConfigurable,
      'need_to_configure': needToConfigure,
      'is_combo': isCombo,
      'combo_ids': comboIds,
      'tracking': tracking,
      'standard_price': standardPrice,
      'active': active,
      'available_in_pos': availableInPos,
      'pos_categ_ids': posCategoryIds,
      'display_name': displayName,
      'complete_name': completeName,
    };
  }

  // Helper methods for product functionality
  String get productDisplayName {
    return defaultCode != null ? '[$defaultCode] $name' : name;
  }

  bool get canBeDisplayed {
    return active && availableInPos;
  }

  String? getImageUrl() {
    if (image128 != null && image128!.isNotEmpty) {
      // Return the image URL - this will be handled by the service
      return image128;
    }
    return null;
  }

  String? getTemplateImageUrl() {
    if (productTemplateId != null && image128 != null && image128!.isNotEmpty) {
      // Return template image URL
      return image128;
    }
    return null;
  }

  String get searchString {
    final fields = [displayName ?? name, barcode, defaultCode];
    return fields
        .where((field) => field != null && field.isNotEmpty)
        .join(' ');
  }
}

// Product Attribute Line model
class OdooProductAttributeLine {
  final int id;
  final int attributeId;
  final String attributeName;
  final List<OdooProductAttributeValue> productTemplateValueIds;
  final bool? createVariant;

  OdooProductAttributeLine({
    required this.id,
    required this.attributeId,
    required this.attributeName,
    required this.productTemplateValueIds,
    this.createVariant = true,
  });

  factory OdooProductAttributeLine.fromJson(Map<String, dynamic> json) {
    return OdooProductAttributeLine(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      attributeId: json['attribute_id'] != null && json['attribute_id'] != false
          ? (json['attribute_id'] is List ? json['attribute_id'][0] : json['attribute_id'] as int)
          : 0,
      attributeName: json['attribute_name'] != null && json['attribute_name'] != false 
          ? json['attribute_name'] as String : '',
              productTemplateValueIds: [
          // Since we can't fetch actual attribute values, create dummy ones for the popup to work
          OdooProductAttributeValue(
            id: 1,
            name: 'Default',
            attributeId: json['attribute_id'] ?? 0,
            attributeName: json['attribute_name'] ?? '',
          ),
        ],
      createVariant: null, // Field doesn't exist in this Odoo instance
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'attribute_id': attributeId,
      'attribute_name': attributeName,
      // 'product_template_value_ids': productTemplateValueIds.map((value) => value.toJson()).toList(), // Field not available
      // 'create_variant': createVariant, // Field doesn't exist in this Odoo instance
    };
  }
}

// Product Attribute Value model
class OdooProductAttributeValue {
  final int id;
  final String name;
  final int attributeId;
  final String attributeName;
  final bool excluded;

  OdooProductAttributeValue({
    required this.id,
    required this.name,
    required this.attributeId,
    required this.attributeName,
    this.excluded = false,
  });

  factory OdooProductAttributeValue.fromJson(Map<String, dynamic> json) {
    return OdooProductAttributeValue(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      name: json['name'] != null && json['name'] != false ? json['name'] as String : '',
      attributeId: json['attribute_id'] != null && json['attribute_id'] != false
          ? (json['attribute_id'] is List ? json['attribute_id'][0] : json['attribute_id'] as int)
          : 0,
      attributeName: json['attribute_name'] != null && json['attribute_name'] != false 
          ? json['attribute_name'] as String : '',
      excluded: json['excluded'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'attribute_id': attributeId,
      'attribute_name': attributeName,
      'excluded': excluded,
    };
  }
}

// Product Variant model
class OdooProductVariant {
  final int id;
  final String name;
  final String? barcode;
  final double listPrice;
  final double? standardPrice;
  final String? image128;
  final Map<String, dynamic>? attributeValues; // This field may not exist in this Odoo instance
  final bool active;

  OdooProductVariant({
    required this.id,
    required this.name,
    this.barcode,
    required this.listPrice,
    this.standardPrice,
    this.image128,
    this.attributeValues,
    this.active = true,
  });

  factory OdooProductVariant.fromJson(Map<String, dynamic> json) {
    return OdooProductVariant(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      name: json['name'] != null && json['name'] != false ? json['name'] as String : '',
      barcode: json['barcode'] != null && json['barcode'] != false ? json['barcode'] as String : null,
      listPrice: json['list_price'] != null && json['list_price'] != false
          ? (json['list_price'] is num ? json['list_price'].toDouble() : 0.0)
          : 0.0,
      standardPrice: json['standard_price'] != null && json['standard_price'] != false
          ? (json['standard_price'] is num ? json['standard_price'].toDouble() : 0.0)
          : null,
      image128: json['image_128'] != null && json['image_128'] != false ? json['image_128'] as String : null,
      attributeValues: json['attribute_values'] != null && json['attribute_values'] != false 
          ? Map<String, dynamic>.from(json['attribute_values'])
          : null,
      active: json['active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'list_price': listPrice,
      'standard_price': standardPrice,
      'image_128': image128,
      // 'attribute_values': attributeValues, // Field not available in this Odoo instance
      'active': active,
    };
  }
}

// Enhanced Product Category model
class OdooProductCategory {
  final int id;
  final String name;
  final int? parentId;
  final String? completeName;
  final bool hasImage;
  final String? image128;
  final List<int>? childIds;
  final List<int>? parentIds;

  OdooProductCategory({
    required this.id,
    required this.name,
    this.parentId,
    this.completeName,
    this.hasImage = false,
    this.image128,
    this.childIds,
    this.parentIds,
  });

  factory OdooProductCategory.fromJson(Map<String, dynamic> json) {
    return OdooProductCategory(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      name: json['name'] != null && json['name'] != false ? json['name'] as String : '',
      parentId: json['parent_id'] != null && json['parent_id'] != false
          ? (json['parent_id'] is List ? json['parent_id'][0] : json['parent_id'] as int)
          : null,
      completeName: json['complete_name'] != null && json['complete_name'] != false ? json['complete_name'] as String : null,
      hasImage: json['image_128'] != null && json['image_128'] != false,
      image128: json['image_128'] != null && json['image_128'] != false ? json['image_128'] as String : null,
      childIds: json['child_ids'] != null && json['child_ids'] != false
          ? (json['child_ids'] is List ? List<int>.from(json['child_ids']) : [json['child_ids'] as int])
          : null,
      parentIds: null, // This field doesn't exist in the user's Odoo instance
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'parent_id': parentId,
      'complete_name': completeName,
      'has_image': hasImage,
      'image_128': image128,
      'child_ids': childIds,
      'parent_ids': parentIds,
    };
  }

  // Helper methods for category hierarchy
  List<OdooProductCategory> getAllChildren(List<OdooProductCategory> allCategories) {
    final children = <OdooProductCategory>[this];
    if (childIds == null || childIds!.isEmpty) {
      return children;
    }
    
    for (final childId in childIds!) {
      final child = allCategories.firstWhere((cat) => cat.id == childId);
      children.addAll(child.getAllChildren(allCategories));
    }
    return children;
  }

  List<OdooProductCategory> getAllParents(List<OdooProductCategory> allCategories) {
    final parents = <OdooProductCategory>[];
    var currentParentId = parentId;
    
    while (currentParentId != null) {
      final parent = allCategories.firstWhere((cat) => cat.id == currentParentId);
      parents.insert(0, parent);
      currentParentId = parent.parentId;
    }
    
    return parents;
  }
}

// Enhanced Tax model
class OdooTax {
  final int id;
  final String name;
  final double amount;
  final bool priceInclude;
  final String amountType;
  final bool active;
  final String? description;
  final List<int>? repartitionLineIds;
  final double? sumRepartitionFactor;

  OdooTax({
    required this.id,
    required this.name,
    required this.amount,
    required this.priceInclude,
    required this.amountType,
    this.active = true,
    this.description,
    this.repartitionLineIds,
    this.sumRepartitionFactor,
  });

  factory OdooTax.fromJson(Map<String, dynamic> json) {
    return OdooTax(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      name: json['name'] != null && json['name'] != false ? json['name'] as String : '',
      amount: json['amount'] != null && json['amount'] != false
          ? (json['amount'] is num ? json['amount'].toDouble() : 0.0)
          : 0.0,
      priceInclude: json['price_include'] ?? false,
      amountType: json['amount_type'] != null && json['amount_type'] != false ? json['amount_type'] as String : 'percent',
      active: json['active'] ?? true,
      description: json['description'] != null && json['description'] != false ? json['description'] as String : null,
      repartitionLineIds: json['repartition_line_ids'] != null && json['repartition_line_ids'] != false
          ? (json['repartition_line_ids'] is List ? List<int>.from(json['repartition_line_ids']) : [json['repartition_line_ids'] as int])
          : null,
      sumRepartitionFactor: json['sum_repartition_factor'] != null && json['sum_repartition_factor'] != false
          ? (json['sum_repartition_factor'] is num ? json['sum_repartition_factor'].toDouble() : 0.0)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'amount': amount,
      'price_include': priceInclude,
      'amount_type': amountType,
      'active': active,
      'description': description,
      'repartition_line_ids': repartitionLineIds,
      'sum_repartition_factor': sumRepartitionFactor,
    };
  }

  // Helper methods for tax calculations
  double calculateTax(double baseAmount) {
    if (amountType == 'percent') {
      return priceInclude 
          ? (baseAmount * amount) / (100 + amount)
          : (baseAmount * amount) / 100;
    } else if (amountType == 'fixed') {
      return amount;
    }
    return 0.0;
  }

  double getTaxAmount(double baseAmount) {
    if (priceInclude) {
      return baseAmount - (baseAmount / (1 + (amount / 100)));
    } else {
      return calculateTax(baseAmount);
    }
  }
}

// Customer model
class OdooCustomer {
  final int id;
  final String name;
  final String? email;
  final String? phone;
  final String? street;
  final String? city;
  final int? countryId;

  OdooCustomer({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.street,
    this.city,
    this.countryId,
  });

  factory OdooCustomer.fromJson(Map<String, dynamic> json) {
    return OdooCustomer(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      name: json['name'] != null && json['name'] != false ? json['name'] as String : '',
      email: json['email'] != null && json['email'] != false ? json['email'] as String : null,
      phone: json['phone'] != null && json['phone'] != false ? json['phone'] as String : null,
      street: json['street'] != null && json['street'] != false ? json['street'] as String : null,
      city: json['city'] != null && json['city'] != false ? json['city'] as String : null,
      countryId: json['country_id'] != null && json['country_id'] != false
          ? (json['country_id'] is List ? json['country_id'][0] : json['country_id'] as int)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'street': street,
      'city': city,
      'country_id': countryId,
    };
  }
}

// POS Configuration model
class OdooPosConfig {
  final int id;
  final String name;
  final List<int>? posSessionIds;
  final int? stockLocationId;
  final List<int>? paymentMethodIds;

  OdooPosConfig({
    required this.id,
    required this.name,
    this.posSessionIds,
    this.stockLocationId,
    this.paymentMethodIds,
  });

  factory OdooPosConfig.fromJson(Map<String, dynamic> json) {
    return OdooPosConfig(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      name: json['name'] != null && json['name'] != false ? json['name'] as String : '',
      posSessionIds: json['pos_session_ids'] != null && json['pos_session_ids'] != false
          ? (json['pos_session_ids'] is List 
              ? List<int>.from(json['pos_session_ids']) 
              : [json['pos_session_ids'] as int])
          : null,
      stockLocationId: json['stock_location_id'] != null && json['stock_location_id'] != false
          ? (json['stock_location_id'] is List ? json['stock_location_id'][0] : json['stock_location_id'] as int)
          : null,
      paymentMethodIds: json['payment_method_ids'] != null && json['payment_method_ids'] != false
          ? (json['payment_method_ids'] is List 
              ? List<int>.from(json['payment_method_ids']) 
              : [json['payment_method_ids'] as int])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'pos_session_ids': posSessionIds,
      'stock_location_id': stockLocationId,
      'payment_method_ids': paymentMethodIds,
    };
  }
}

// POS Session model
class OdooPosSession {
  final int id;
  final String name;
  final String state;
  final int? userId;
  final DateTime? startAt;
  final DateTime? stopAt;
  final double? cashRegisterBalanceStart;
  final double? cashRegisterBalanceEnd;

  OdooPosSession({
    required this.id,
    required this.name,
    required this.state,
    this.userId,
    this.startAt,
    this.stopAt,
    this.cashRegisterBalanceStart,
    this.cashRegisterBalanceEnd,
  });

  factory OdooPosSession.fromJson(Map<String, dynamic> json) {
    return OdooPosSession(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      name: json['name'] != null && json['name'] != false ? json['name'] as String : '',
      state: json['state'] != null && json['state'] != false ? json['state'] as String : 'opening_control',
      userId: json['user_id'] != null && json['user_id'] != false
          ? (json['user_id'] is List ? json['user_id'][0] : json['user_id'] as int)
          : null,
      startAt: json['start_at'] != null && json['start_at'] != false
          ? DateTime.parse(json['start_at']) 
          : null,
      stopAt: json['stop_at'] != null && json['stop_at'] != false
          ? DateTime.parse(json['stop_at']) 
          : null,
      cashRegisterBalanceStart: json['cash_register_balance_start'] != null && json['cash_register_balance_start'] != false
          ? (json['cash_register_balance_start'] is num ? json['cash_register_balance_start'].toDouble() : 0.0)
          : 0.0,
      cashRegisterBalanceEnd: json['cash_register_balance_end'] != null && json['cash_register_balance_end'] != false
          ? (json['cash_register_balance_end'] is num ? json['cash_register_balance_end'].toDouble() : 0.0)
          : 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'state': state,
      'user_id': userId,
      'start_at': startAt?.toIso8601String(),
      'stop_at': stopAt?.toIso8601String(),
      'cash_register_balance_start': cashRegisterBalanceStart,
      'cash_register_balance_end': cashRegisterBalanceEnd,
    };
  }
}

// Payment Method model
class OdooPaymentMethod {
  final int id;
  final String name;
  final String type;
  final bool isCashCount;
  final int? receivableAccountId;

  OdooPaymentMethod({
    required this.id,
    required this.name,
    required this.type,
    required this.isCashCount,
    this.receivableAccountId,
  });

  factory OdooPaymentMethod.fromJson(Map<String, dynamic> json) {
    return OdooPaymentMethod(
      id: json['id'] != null && json['id'] != false ? json['id'] as int : 0,
      name: json['name'] != null && json['name'] != false ? json['name'] as String : '',
      type: json['type'] != null && json['type'] != false ? json['type'] as String : 'cash',
      isCashCount: json['is_cash_count'] ?? false,
      receivableAccountId: json['receivable_account_id'] != null && json['receivable_account_id'] != false
          ? (json['receivable_account_id'] is List ? json['receivable_account_id'][0] : json['receivable_account_id'] as int)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'is_cash_count': isCashCount,
      'receivable_account_id': receivableAccountId,
    };
  }
}

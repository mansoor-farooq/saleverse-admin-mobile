/// Offline catalog used by the demo flow until the inventory API is connected.
///
/// Keep this model deliberately close to the fields expected from the future
/// product endpoint so the static list can later be replaced by a repository.
class DemoProduct {
  const DemoProduct({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.vendor,
    required this.warehouse,
    required this.pieces,
    required this.reorderLevel,
    required this.unit,
    String? imagePath,
    String? imageAsset,
  }) : imagePath = imagePath ?? imageAsset ?? '';

  final String id;
  final String name;
  final String sku;
  final String category;
  final String vendor;
  final String warehouse;
  final int pieces;
  final int reorderLevel;
  final String unit;
  final String imagePath;

  bool get isCooling => category == 'Cooling';
  bool get isLowStock => pieces <= reorderLevel;
}

const demoWarehouses = <String>[
  'Karachi Central Warehouse',
  'Lahore Distribution Center',
  'Islamabad Cold Store',
];

const demoVendors = <String>[
  'Fresh Farms Ltd.',
  'Dairy Delight',
  'Green Valley Suppliers',
  'National Foods Co.',
  'PakHarvest Traders',
];

const demoProducts = <DemoProduct>[
  DemoProduct(id: 'p-001', name: 'Fresh Milk 1L', sku: 'MIL-001', category: 'Cooling', vendor: 'Fresh Farms Ltd.', warehouse: 'Karachi Central Warehouse', pieces: 240, reorderLevel: 80, unit: 'bottle', imagePath: 'assets/products/real_fresh_milk_1l.png'),
  DemoProduct(id: 'p-002', name: 'Yogurt 500g', sku: 'YOG-002', category: 'Cooling', vendor: 'Dairy Delight', warehouse: 'Karachi Central Warehouse', pieces: 120, reorderLevel: 60, unit: 'cup', imageAsset: 'assets/products/real_yogurt_500g.png'),
  DemoProduct(id: 'p-003', name: 'Cheese 200g', sku: 'CHE-003', category: 'Cooling', vendor: 'Dairy Delight', warehouse: 'Karachi Central Warehouse', pieces: 60, reorderLevel: 75, unit: 'pack', imageAsset: 'assets/products/real_cheese_200g.png'),
  DemoProduct(id: 'p-004', name: 'Butter 250g', sku: 'BUT-004', category: 'Cooling', vendor: 'Dairy Delight', warehouse: 'Lahore Distribution Center', pieces: 94, reorderLevel: 40, unit: 'pack', imageAsset: 'assets/products/real_butter_250g.png'),
  DemoProduct(id: 'p-005', name: 'Cream 200ml', sku: 'CRM-005', category: 'Cooling', vendor: 'Fresh Farms Ltd.', warehouse: 'Islamabad Cold Store', pieces: 72, reorderLevel: 30, unit: 'pack', imageAsset: 'assets/products/real_cream_200ml.png'),
  DemoProduct(id: 'p-006', name: 'Fruit Yogurt 400g', sku: 'FYD-006', category: 'Cooling', vendor: 'Dairy Delight', warehouse: 'Lahore Distribution Center', pieces: 156, reorderLevel: 50, unit: 'cup', imageAsset: 'assets/products/real_fruit_yogurt_400g.png'),
  DemoProduct(id: 'p-007', name: 'Frozen Peas 1kg', sku: 'FPE-007', category: 'Cooling', vendor: 'Green Valley Suppliers', warehouse: 'Islamabad Cold Store', pieces: 38, reorderLevel: 45, unit: 'bag', imageAsset: 'assets/products/real_frozen_peas_1kg.png'),
  DemoProduct(id: 'p-008', name: 'Chicken Nuggets 500g', sku: 'CHN-008', category: 'Cooling', vendor: 'Green Valley Suppliers', warehouse: 'Karachi Central Warehouse', pieces: 88, reorderLevel: 35, unit: 'pack', imageAsset: 'assets/products/real_chicken_nuggets_500g.png'),
  DemoProduct(id: 'p-009', name: 'Vanilla Ice Cream 1L', sku: 'ICE-009', category: 'Cooling', vendor: 'Green Valley Suppliers', warehouse: 'Islamabad Cold Store', pieces: 44, reorderLevel: 30, unit: 'tub', imageAsset: 'assets/products/real_vanilla_icecream_1l.png'),
  DemoProduct(id: 'p-010', name: 'Mineral Water 1.5L', sku: 'WTR-010', category: 'Non-cooling', vendor: 'National Foods Co.', warehouse: 'Karachi Central Warehouse', pieces: 540, reorderLevel: 180, unit: 'bottle', imageAsset: 'assets/products/real_mineral_water_15l.png'),
  DemoProduct(id: 'p-011', name: 'Rice Premium 5kg', sku: 'RIC-011', category: 'Non-cooling', vendor: 'PakHarvest Traders', warehouse: 'Karachi Central Warehouse', pieces: 132, reorderLevel: 50, unit: 'bag', imageAsset: 'assets/products/real_rice_premium_5kg.png'),
  DemoProduct(id: 'p-012', name: 'Basmati Rice 10kg', sku: 'BAS-012', category: 'Non-cooling', vendor: 'PakHarvest Traders', warehouse: 'Lahore Distribution Center', pieces: 84, reorderLevel: 35, unit: 'bag', imageAsset: 'assets/products/real_basmati_rice_10kg.png'),
  DemoProduct(id: 'p-013', name: 'Wheat Flour 5kg', sku: 'FLR-013', category: 'Non-cooling', vendor: 'PakHarvest Traders', warehouse: 'Lahore Distribution Center', pieces: 210, reorderLevel: 70, unit: 'bag', imageAsset: 'assets/products/real_wheat_flour_5kg.png'),
  DemoProduct(id: 'p-014', name: 'Cooking Oil 1L', sku: 'OIL-014', category: 'Non-cooling', vendor: 'National Foods Co.', warehouse: 'Karachi Central Warehouse', pieces: 186, reorderLevel: 60, unit: 'bottle', imageAsset: 'assets/products/real_cooking_oil_1l.png'),
  DemoProduct(id: 'p-015', name: 'Sugar 2kg', sku: 'SUG-015', category: 'Non-cooling', vendor: 'PakHarvest Traders', warehouse: 'Islamabad Cold Store', pieces: 96, reorderLevel: 40, unit: 'bag', imageAsset: 'assets/products/real_sugar_2kg.png'),
  DemoProduct(id: 'p-016', name: 'Black Tea 475g', sku: 'TEA-016', category: 'Non-cooling', vendor: 'National Foods Co.', warehouse: 'Karachi Central Warehouse', pieces: 68, reorderLevel: 25, unit: 'box', imageAsset: 'assets/products/real_black_tea_475g.png'),
  DemoProduct(id: 'p-017', name: 'Instant Coffee 100g', sku: 'COF-017', category: 'Non-cooling', vendor: 'National Foods Co.', warehouse: 'Lahore Distribution Center', pieces: 46, reorderLevel: 20, unit: 'jar', imageAsset: 'assets/products/real_instant_coffee_100g.png'),
  DemoProduct(id: 'p-018', name: 'Tomato Ketchup 500g', sku: 'KET-018', category: 'Non-cooling', vendor: 'National Foods Co.', warehouse: 'Karachi Central Warehouse', pieces: 112, reorderLevel: 40, unit: 'bottle', imageAsset: 'assets/products/real_tomato_ketchup_500g.png'),
  DemoProduct(id: 'p-019', name: 'Mixed Fruit Jam 450g', sku: 'JAM-019', category: 'Non-cooling', vendor: 'National Foods Co.', warehouse: 'Islamabad Cold Store', pieces: 58, reorderLevel: 25, unit: 'jar', imageAsset: 'assets/products/real_mixed_fruit_jam_450g.png'),
  DemoProduct(id: 'p-020', name: 'Chocolate Biscuits 120g', sku: 'BIS-020', category: 'Non-cooling', vendor: 'Green Valley Suppliers', warehouse: 'Karachi Central Warehouse', pieces: 268, reorderLevel: 90, unit: 'pack', imageAsset: 'assets/products/real_chocolate_biscuits_120g.png'),
  DemoProduct(id: 'p-021', name: 'Salted Potato Chips 75g', sku: 'CHP-021', category: 'Non-cooling', vendor: 'Green Valley Suppliers', warehouse: 'Lahore Distribution Center', pieces: 198, reorderLevel: 70, unit: 'pack', imageAsset: 'assets/products/real_potato_chips_75g.png'),
  DemoProduct(id: 'p-022', name: 'Dishwashing Liquid 500ml', sku: 'DWL-022', category: 'Non-cooling', vendor: 'National Foods Co.', warehouse: 'Karachi Central Warehouse', pieces: 78, reorderLevel: 25, unit: 'bottle', imageAsset: 'assets/products/real_dishwashing_liquid_500ml.png'),
  DemoProduct(id: 'p-023', name: 'Laundry Detergent 1kg', sku: 'DET-023', category: 'Non-cooling', vendor: 'National Foods Co.', warehouse: 'Lahore Distribution Center', pieces: 105, reorderLevel: 35, unit: 'pack', imageAsset: 'assets/products/real_laundry_detergent_1kg.png'),
  DemoProduct(id: 'p-024', name: 'Hand Wash 250ml', sku: 'HWS-024', category: 'Non-cooling', vendor: 'Fresh Farms Ltd.', warehouse: 'Islamabad Cold Store', pieces: 41, reorderLevel: 20, unit: 'bottle', imageAsset: 'assets/products/real_hand_wash_250ml.png'),
  DemoProduct(id: 'p-025', name: 'Paper Towels 2-Roll', sku: 'TWL-025', category: 'Non-cooling', vendor: 'Green Valley Suppliers', warehouse: 'Karachi Central Warehouse', pieces: 32, reorderLevel: 30, unit: 'pack', imageAsset: 'assets/products/real_paper_towels_2roll.png'),
];

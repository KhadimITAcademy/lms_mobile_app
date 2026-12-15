import 'package:material_ui/material_ui.dart';

import 'course_model.dart';
import 'json.dart';

/// Exam voucher vendor (comptia_categories).
class VendorModel {
  final int id;
  final String name;
  final Color color;
  final int voucherCount;

  // ---- from the server ----
  final String? image;
  final String description;

  const VendorModel(this.id, this.name, this.color, this.voucherCount,
      {this.image, this.description = ''});

  static const _palette = [
    Color(0xFFE11D48),
    Color(0xFF0EA5E9),
    Color(0xFF16A34A),
    Color(0xFF7C3AED),
    Color(0xFFF59E0B),
    Color(0xFF0891B2),
  ];

  /// GET /v1/vouchers → []
  factory VendorModel.fromJson(Map<String, dynamic> j) {
    final id = J.integer(j['id']);
    return VendorModel(
      id,
      J.str(j['name']),
      _palette[id.abs() % _palette.length],
      J.integer(j['voucher_count']),
      image: J.strOrNull(j['image']),
      description: J.str(j['description']),
    );
  }
}

/// GET /v1/vouchers/{id}: the vendor page (about, skills, exam details,
/// objectives, career path, resources) and its products in 3 groups.
class VendorDetails {
  final VendorModel vendor;
  final String description; // editor HTML
  final List<String> skills;
  final List<(String, String)> examDetails; // label, value
  final String objectives; // editor HTML
  final String? careerPathImage;
  final String careerPathText; // editor HTML
  final List<VideoResource> resources;
  final String resourcesText;
  final List<VoucherModel> exam;
  final List<VoucherModel> learning;
  final List<VoucherModel> bundle;
  final String url;

  const VendorDetails({
    required this.vendor,
    this.description = '',
    this.skills = const [],
    this.examDetails = const [],
    this.objectives = '',
    this.careerPathImage,
    this.careerPathText = '',
    this.resources = const [],
    this.resourcesText = '',
    this.exam = const [],
    this.learning = const [],
    this.bundle = const [],
    this.url = '',
  });

  List<VoucherModel> get all => [...exam, ...learning, ...bundle];

  factory VendorDetails.fromJson(Map<String, dynamic> j) {
    final groups = J.map(j['groups']);
    final vendor = VendorModel.fromJson(j);
    List<VoucherModel> group(String k) =>
        J.objects(groups[k], (v) => VoucherModel.fromJson(v, vendor.id));
    final exam = group('exam');
    final learning = group('learning');
    final bundle = group('bundle');
    return VendorDetails(
      vendor: VendorModel(vendor.id, vendor.name, vendor.color,
          exam.length + learning.length + bundle.length,
          image: vendor.image),
      description: J.str(j['description']),
      skills: J.strings(j['skills']),
      examDetails: [
        for (final d in J.list(j['exam_details']))
          if (d is Map<String, dynamic>) (J.str(d['label']), J.str(d['value']))
      ],
      objectives: J.str(j['objectives']),
      careerPathImage: J.strOrNull(j['career_path_image']),
      careerPathText: J.str(j['career_path_text']),
      resources: J.objects(j['resources'], VideoResource.fromJson),
      resourcesText: J.str(j['resources_text']),
      exam: exam,
      learning: learning,
      bundle: bundle,
      url: J.str(j['url']),
    );
  }
}

/// A YouTube video on the vendor page ("Resources").
class VideoResource {
  final String title;
  final String url;
  final String thumbnail;
  const VideoResource(this.title, this.url, this.thumbnail);

  factory VideoResource.fromJson(Map<String, dynamic> j) => VideoResource(
      J.str(j['title']), J.str(j['url']), J.str(j['thumbnail']));
}

class VoucherModel {
  final int id;
  final int vendorId;
  final String examName;
  final String examCode;
  final double price;
  final double? oldPrice;
  final String validity;

  // ---- from the server ----
  final String type; // exam | learning | bundle
  final String details;
  final String priceText;
  final String? oldPriceText;
  final int savePercent;
  final bool available;
  final bool soldOut;
  final int? stockLeft;
  final int? maxQuantity;
  final String expiry;
  final int trainingCount;

  const VoucherModel({
    required this.id,
    required this.vendorId,
    required this.examName,
    required this.examCode,
    required this.price,
    this.oldPrice,
    this.validity = '12 months',
    this.type = 'exam',
    this.details = '',
    this.priceText = '',
    this.oldPriceText,
    this.savePercent = 0,
    this.available = true,
    this.soldOut = false,
    this.stockLeft,
    this.maxQuantity,
    this.expiry = '',
    this.trainingCount = 0,
  });

  /// /v1/vouchers/{id} → groups.exam[] / learning[] / bundle[]
  factory VoucherModel.fromJson(Map<String, dynamic> j, [int vendorId = 0]) {
    final price = J.dbl(j['price']);
    return VoucherModel(
      id: J.integer(j['id']),
      vendorId: vendorId,
      examName: J.str(j['name']),
      examCode: '',
      price: price,
      oldPrice: J.dblOrNull(j['old_price']),
      type: J.str(j['type'], 'exam'),
      details: J.str(j['details']),
      priceText: J.str(j['price_text'], '\$${price.toStringAsFixed(2)}'),
      oldPriceText: J.strOrNull(j['old_price_text']),
      savePercent: J.integer(j['save_percent']),
      available: J.boolean(j['available'], true),
      soldOut: J.boolean(j['sold_out']),
      stockLeft: j['stock_left'] == null ? null : J.integer(j['stock_left']),
      maxQuantity:
          j['max_order_quantity'] == null ? null : J.integer(j['max_order_quantity']),
      expiry: J.date(j['expiry_date']),
      trainingCount: J.integer(j['training_count']),
    );
  }

  /// Can it be bought now?
  bool get canBuy => available && !soldOut;
}

class CartItem {
  final CourseModel course;
  final String? training;
  final double trainingPrice;
  const CartItem(this.course, {this.training, this.trainingPrice = 0});
}

class TrainingBatch {
  final String name;
  final String dates;
  final String time;
  final int seats;
  const TrainingBatch(this.name, this.dates, this.time, this.seats);
}

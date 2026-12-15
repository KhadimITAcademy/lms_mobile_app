import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/catalog_models.dart';
import '../../models/json.dart';
import '../../models/purchase_models.dart';

/// API Phase 5.2: purchase history + invoice, my vouchers + voucher offers,
/// exam / NCTA bookings, my trainings. Laravel: Api/V1/PurchaseController.
/// Paying (approved offer, unpaid booking) is the Phase 4 checkout
/// (`CheckoutRequest.voucherOffer` / `CheckoutRequest.booking`); requesting an
/// offer is `CheckoutRepository.requestVoucher`.
class PurchaseRepository {
  PurchaseRepository._();
  static final PurchaseRepository instance = PurchaseRepository._();

  final _api = ApiClient.instance;

  /// Page 1 also has the offline payments still waiting / rejected.
  Future<Paged<PurchaseRow>> purchases({int page = 1}) async {
    final res = await _api.v1Get(ApiEndpoints.purchases, query: {'page': page});
    return Paged.from(res.list, res.meta, PurchaseRow.fromJson);
  }

  Future<InvoiceData> invoice(int id) async =>
      InvoiceData.fromJson((await _api.v1Get(ApiEndpoints.invoice(id))).map);

  Future<VouchersData> vouchers() async =>
      VouchersData.fromJson((await _api.v1Get(ApiEndpoints.myVouchers)).map);

  Future<BookingsData> bookings({int page = 1}) async {
    final res = await _api.v1Get(ApiEndpoints.myExamBookings, query: {'page': page});
    return BookingsData.fromJson(res.map, res.meta);
  }

  Future<BookingDetail> booking(BookingRef ref) async => BookingDetail.fromJson(
        (await _api.v1Get(ref.isNcta
                ? ApiEndpoints.myNctaBooking(ref.bookingNo)
                : ApiEndpoints.myExamBooking(ref.bookingNo)))
            .map,
      );

  Future<List<MyTraining>> trainings() async =>
      J.objects((await _api.v1Get(ApiEndpoints.myTrainings)).list, MyTraining.fromJson);
}


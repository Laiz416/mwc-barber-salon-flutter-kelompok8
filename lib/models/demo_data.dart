enum AccountRole { customer, staff, owner }

class DemoAccount {
  final String name, username, detail, photo, phone;
  final AccountRole role;
  final String uid;
  const DemoAccount(this.name, this.username, this.detail, this.photo, this.phone, this.role, {this.uid = ''});
}

class Service {
  final int id, price, duration;
  final String name, shortName, category, package, description, photo;
  final bool active;
  const Service(this.id, this.name, this.shortName, this.category, this.package, this.price, this.duration, this.description, {this.active = true, this.photo = ''});
}

final services = <Service>[];
final accounts = <DemoAccount>[];

List<Service> activeServices(String category) =>
    services.where((s) => s.active && s.category == category).toList();

class Employee {
  final int id, dayOff, start, end;
  final String name, type, job, photo;
  final bool active;
  final List<int>? daysOff;
  const Employee(this.id, this.name, this.type, this.job, this.photo, this.start, this.end, this.dayOff, {this.active = true, this.daysOff});
  List<int> get weeklyDaysOff => daysOff ?? (dayOff >= 1 && dayOff <= 7 ? [dayOff] : <int>[]);
}

final employees = <Employee>[];

class DemoProof {
  final String file;
  final int id;
  final DateTime uploaded;
  String status, reason = '', reviewer = '';
  DateTime? reviewed;
  DemoProof(this.file, this.uploaded, {this.status = 'Menunggu', this.reviewed, this.reviewer = '', this.id = 0});
}

class DemoReservation {
  final int id, employee;
  int minute;
  final Service item;
  final Employee worker;
  DemoAccount account;
  DateTime date;
  final DateTime created;
  String status;
  final String? color;
  final List<DemoProof> proofs = [];
  DateTime? completed, actualArrival, cancelled, originalStart, rescheduledAt, paymentDeadline, retryDeadline;
  String attendanceBy = '', cancelBy = 'Sistem', cancelReason = '';
  DemoReservation(this.id, this.account, this.item, this.worker, this.date, this.minute, this.created, this.status, this.color):employee=worker.id;
  int get service => item.id;
  DemoProof? get latest => proofs.isEmpty ? null : proofs.last;
  String get proof => latest?.status ?? '';
  // Transaksi diakui pada verifikasi Valid, bukan saat konfirmasi kehadiran.
  // Hanya satu nominal snapshot per reservasi, termasuk bila status berubah.
  DateTime? get validPaymentAt {
    DateTime? first;
    for (final p in proofs) {
      final checked=p.reviewed;
      if(p.status=='Valid' && checked!=null && (first==null || checked.isBefore(first))) {
        first=checked;
      }
    }
    return first;
  }
  DateTime get start => DateTime.utc(date.year, date.month, date.day).add(Duration(minutes: minute));
  DateTime get end => start.add(Duration(minutes: item.duration));
  DateTime get uploadDeadline => proof == 'Ditolak' ? (retryDeadline ?? created.add(const Duration(minutes:15))) : (paymentDeadline ?? created.add(const Duration(minutes:15)));
  bool get verificationOpen => status == 'Dipesan' && proof == 'Menunggu' && nowWib.isBefore(start);
  DateTime get verificationTarget => start.subtract(const Duration(hours:1));
  DateTime get verificationDeadline => start.subtract(const Duration(minutes:30));
  bool get overdueVerification => status == 'Dipesan' && proof == 'Menunggu' && !nowWib.isBefore(verificationDeadline);
  bool get canUpload => status == 'Dipesan' && nowWib.isBefore(start) && !nowWib.isAfter(uploadDeadline) && (proofs.isEmpty || (proofs.length==1 && proof=='Ditolak'));
  bool get attendanceOpen => status=='Dikonfirmasi' && sameDay(start,nowWib) && !nowWib.isBefore(start.subtract(const Duration(hours:2)));
  bool get canReschedule => status=='Dikonfirmasi' && originalStart==null && !nowWib.isAfter(start.subtract(const Duration(hours:1)));
  void updateFrom(DemoReservation other) {
    account=other.account; date=other.date; minute=other.minute; status=other.status;
    proofs..clear()..addAll(other.proofs); completed=other.completed; actualArrival=other.actualArrival; cancelled=other.cancelled; originalStart=other.originalStart; rescheduledAt=other.rescheduledAt;
    paymentDeadline=other.paymentDeadline; retryDeadline=other.retryDeadline; attendanceBy=other.attendanceBy; cancelBy=other.cancelBy; cancelReason=other.cancelReason;
  }
}

class OpeningHours {
  final int day, open, close;
  final bool active;
  const OpeningHours(this.day, this.open, this.close, this.active);
}
final openingHours = List.generate(7, (i) => OpeningHours(i+1, 540, 1200, false));
String get openingLabel {
  if(holidayOn(nowWib)!=null)return 'LIBUR';
  final h = openingHours[nowWib.weekday - 1];
  final m = nowWib.hour * 60 + nowWib.minute;
  return h.active && m >= h.open && m < h.close ? 'BUKA ${clock(h.open)}–${clock(h.close)}' : 'TUTUP';
}
final reminderEnabled = <String,bool>{};
class SpecialHoliday {
  final int id;
  final DateTime start,end;
  final String reason;
  const SpecialHoliday(this.id,this.start,this.end,this.reason);
  bool covers(DateTime day) {
    final d=wibDate(day);
    return !d.isBefore(wibDate(start))&&!d.isAfter(wibDate(end));
  }
  String get period => sameDay(start,end)?fullDate(start):'${fullDate(start)} – ${fullDate(end)}';
}
final specialHolidays=<SpecialHoliday>[];
class EmployeeHoliday extends SpecialHoliday {
  final int employeeId;
  const EmployeeHoliday(int id, this.employeeId, DateTime start, DateTime end, String reason):super(id,start,end,reason);
}
// Hanya Admin mengisi cache berisi alasan libur pribadi.
final employeeHolidays=<EmployeeHoliday>[];
SpecialHoliday? holidayOn(DateTime day) {
  for(final h in specialHolidays){if(h.covers(day))return h;}
  return null;
}
String holidayMessage(SpecialHoliday h)=>'MWC BARBER tutup karena ${h.reason} (${h.period}). Pilih tanggal lain.';
String accountPhoto(DemoAccount a) {
  for(final p in accounts){if(p.uid==a.uid)return p.photo;}
  return a.photo.startsWith('profil/')?'person':a.photo;
}
DateTime get nowWib => DateTime.now().toUtc().add(const Duration(hours:7));
DateTime wibStamp(String input) => DateTime.parse(input).toUtc().add(const Duration(hours:7));
DateTime? maybeWib(dynamic input) => input==null?null:wibStamp(input.toString());
DateTime wibDate(DateTime d) => DateTime.utc(d.year,d.month,d.day);
String dateKey(DateTime d)=>'${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
final reservations = <DemoReservation>[];
// Ketersediaan pelanggan dibaca via RPC, bukan membaca reservasi orang lain.
final occupiedSlots = <String,List<List<int>>>{};
String slotKey(int e,DateTime d)=>'$e/${dateKey(d)}';
bool slotLoaded(int e,DateTime d)=>occupiedSlots.containsKey(slotKey(e,d));
// RPC memberi blok sepanjang hari untuk libur khusus, tanpa mengirim alasan.
bool employeeSpecialDayOff(int e,DateTime d)=>occupiedSlots[slotKey(e,d)]?.any((b)=>b[0]==0&&b[1]==1440)??false;
bool employeeDayOff(Employee e,DateTime d)=>e.weeklyDaysOff.contains(d.weekday)||employeeSpecialDayOff(e.id,d);

String rupiah(int n) {
  final s = n.toString();
  return 'Rp ' + s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
}
String clock(int minute) => (minute ~/ 60).toString().padLeft(2, '0') + ':' + (minute % 60).toString().padLeft(2, '0');
bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
const weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
String dateLabel(DateTime d) => d.day.toString() + ' ' + months[d.month - 1];
String dateShort(DateTime d) => weekdays[d.weekday - 1] + ', ' + d.day.toString();
String schedule(DemoReservation r) => dateTimeLabel(r.start);

bool withinPeriod(DateTime date, String period, {DateTime? reference}) {
  final now=reference??nowWib;
  switch (period) {
    case 'Harian': return sameDay(date, now);
    case 'Mingguan':
      final monday = DateTime.utc(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
      return !date.isBefore(monday) && date.isBefore(monday.add(const Duration(days: 7)));
    case 'Bulanan': return date.year == now.year && date.month == now.month;
    case 'Tahunan': return date.year == now.year;
    default: return false;
  }
}

// R12: bukti Valid yang telah diperiksa masuk Total Transaksi sekali per reservasi.
List<DemoReservation> paidReservationsInPeriod(Iterable<DemoReservation> rows,String period,{DateTime? reference}) {
  final now=reference??nowWib;
  return rows.where((r) {
    final checked=r.validPaymentAt;
    return checked!=null && withinPeriod(checked,period,reference:now);
  }).toList();
}

// R9: pemesanan baru ditutup tepat H-2; reschedule menerima jarak tepat 2 jam.
bool bookingTimeAllowed(DateTime start, DateTime now, {bool reschedule = false}) {
  final threshold = now.add(const Duration(hours:2));
  return reschedule ? !start.isBefore(threshold) : start.isAfter(threshold);
}

bool slotAvailable(Service s, Employee e, DateTime date, int minute, {int? excludeId, bool historical = false}) {
  final start = DateTime.utc(date.year, date.month, date.day).add(Duration(minutes: minute));
  final hours = openingHours[date.weekday - 1];
  final opening = hours.open, closing = hours.close;
  if (holidayOn(date)!=null || (!historical && !s.active) || !e.active || !hours.active || minute < 0 || minute >= 1440 || minute % 15 != 0 || !bookingTimeAllowed(start, nowWib, reschedule: historical) ||
      employeeDayOff(e,date) ||
      minute < opening || minute < e.start || minute + s.duration > closing ||
      minute + s.duration > e.end || e.type != (s.category == 'Salon' ? 'Stylist' : 'Barber')) return false;
  final blocks=occupiedSlots[slotKey(e.id,date)];
  if(blocks==null)return false;
  DemoReservation? old;
  for(final r in reservations){if(r.id==excludeId)old=r;}
  final excluded=old;
  return !blocks.any((b){
    if(excluded!=null && sameDay(excluded.date,date) && b[0]==excluded.minute && b[1]==excluded.minute+excluded.item.duration)return false;
    return minute<b[1] && minute+s.duration>b[0];
  });
}


String fullDate(DateTime d) => '${dateLabel(d)} ${d.year}';
String dateTimeLabel(DateTime d) => '${fullDate(d)}, ${clock(d.hour*60+d.minute)} WIB';
bool validPhone(String value) => RegExp(r'^0[0-9]{9,13}$').hasMatch(value);
bool isAdmin(DemoAccount a) => a.role != AccountRole.customer;
bool isOwner(DemoAccount a) => a.role == AccountRole.owner;
bool isStaff(DemoAccount a) => a.role == AccountRole.staff;
bool owns(DemoAccount a, DemoReservation r) => a.role == AccountRole.customer && r.account.uid == a.uid;
bool locksSlot(DemoReservation r) => r.status != 'Batal' &&
  (r.status != 'Selesai' || r.end.isAfter(nowWib));

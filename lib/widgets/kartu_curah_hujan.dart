import 'package:material_ui/material_ui.dart';

import '../models/korelasi_response.dart';
import '../services/location_service.dart';

class KartuCurahHujan extends StatelessWidget {
  const KartuCurahHujan({
    Key? key,
    required this.data,
    required this.isLoading,
    required this.errorMessage,
    required this.isStale,
    required this.locationStatus,
    required this.onRequestLocation,
    required this.onOpenSource,
  }) : super(key: key);

  final CurahHujanKorelasi? data;
  final bool isLoading;
  final String? errorMessage;
  final bool isStale;
  final LocationAccessStatus? locationStatus;
  final VoidCallback onRequestLocation;
  final VoidCallback onOpenSource;

  @override
  Widget build(BuildContext context) {
    final bool hasValue = data?.nilai != null;
    final bool needsLocation =
        locationStatus != null &&
        locationStatus != LocationAccessStatus.available;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6E2E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Curah hujan',
            style: TextStyle(
              color: Color(0xFF21191B),
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Data pendamping (bukan dari MAGMA)',
            style: TextStyle(color: Color(0xFF777477), fontSize: 11),
          ),
          const SizedBox(height: 14),
          if (isLoading && !hasValue)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            )
          else if (hasValue)
            _detail(
              'Curah hujan',
              '${data!.nilai.toString().replaceAll('.', ',')} ${data!.unit ?? ''}'
                  .trim(),
            )
          else if (data?.keterangan != null)
            _message(data!.keterangan!)
          else if (errorMessage != null)
            _message(errorMessage!),
          if (hasValue && data?.intervalDetik != null)
            _detail('Interval data', _formatInterval(data!.intervalDetik!)),
          if (hasValue && data?.waktu != null)
            _detail(
              'Waktu data (waktu setempat)',
              _formatObservationTime(data!.waktu!),
            ),
          if (data?.latitude != null && data?.longitude != null)
            _detail(
              'Lokasi data',
              '${data!.latitude!.toStringAsFixed(2)}, '
                  '${data!.longitude!.toStringAsFixed(2)}',
            ),
          if (isStale) ...[
            const SizedBox(height: 6),
            _message(errorMessage ?? 'Data curah hujan terakhir ditampilkan.'),
          ],
          if (isLoading && hasValue) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          if (needsLocation) ...[
            const SizedBox(height: 12),
            _message('Aktifkan lokasi untuk melihat curah hujan di sekitarmu'),
            const SizedBox(height: 6),
            OutlinedButton(
              onPressed: isLoading ? null : onRequestLocation,
              child: const Text('Izinkan lokasi'),
            ),
          ],
          if (data != null) ...[
            const Divider(height: 22),
            TextButton(
              onPressed: onOpenSource,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(
                'Sumber: Open-Meteo (data model cuaca)',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatInterval(num seconds) {
    if (seconds % 60 == 0) {
      return '${seconds ~/ 60} menit';
    }
    return '$seconds detik';
  }

  String _formatObservationTime(String value) {
    final DateTime? parsed = DateTime.tryParse(value);
    if (parsed == null) return value;

    const List<String> monthNames = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${twoDigits(parsed.day)} ${monthNames[parsed.month - 1]} '
        '${parsed.year}, ${twoDigits(parsed.hour)}:${twoDigits(parsed.minute)} '
        '(waktu setempat)';
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF777477),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF21191B),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(String value) {
    return Text(
      value,
      style: const TextStyle(
        color: Color(0xFF666166),
        fontSize: 12,
        height: 1.4,
      ),
    );
  }
}

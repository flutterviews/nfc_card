import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nfc_card/theme.dart';
import 'package:nfc_card/services/nfc_service.dart';
import 'package:nfc_card/services/card_service.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with TickerProviderStateMixin {
  final NFCService _nfcService = NFCService();
  final CardService _cardService = CardService();

  bool _isScanning = false;
  bool _isSuccess = false;
  String _statusMessage = 'Kartani qurilmaga yaqinlashtiring';

  late AnimationController _pulseController;
  late AnimationController _successController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _successAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _successController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _successAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _successController, curve: Curves.elasticOut),
    );

    _startNFCScanning();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _successController.dispose();
    _nfcService.stopNFCReading();
    super.dispose();
  }

  Future<void> _startNFCScanning() async {
    setState(() {
      _isScanning = true;
      _statusMessage = 'Kartani qurilmaga yaqinlashtiring';
    });

    try {
      final available = await _nfcService.isNFCAvailable();
      if (!available) {
        if (mounted) {
          setState(() {
            _isScanning = false;
            _isSuccess = false;
            _statusMessage = 'NFC mavjud emas yoki qo\'llab-quvvatlanmaydi. Iltimos, Android/iOS qurilmada sinab ko\'ring va NFC-ni yoqing.';
          });
        }
        return;
      }

      final card = await _nfcService.startNFCReading();

      if (card != null && mounted) {
        await _cardService.saveCard(card);

        setState(() {
          _isScanning = false;
          _isSuccess = true;
          _statusMessage = 'Karta muvaffaqiyatli o\'qildi!';
        });

        _successController.forward();

        await Future.delayed(const Duration(seconds: 2));

        if (mounted) {
          context.pop();
        }
      } else if (mounted) {
        setState(() {
          _isScanning = false;
          _statusMessage = 'Karta o\'qilmadi. Qaytadan urinib ko\'ring.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isScanning = false;
          _statusMessage = 'Xatolik yuz berdi. Qaytadan urinib ko\'ring.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.close,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () {
            _nfcService.stopNFCReading();
            context.pop();
          },
        ),
        title: Text(
          'Karta Skanerlash',
          style: context.textStyles.titleLarge?.semiBold,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.paddingXl,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              _buildScanAnimation(),
              const SizedBox(height: 48),
              Text(
                _statusMessage,
                style: context.textStyles.headlineSmall?.semiBold,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                _isScanning
                    ? 'NFC texnologiyasi yordamida kartangiz ma\'lumotlarini o\'qib olmoqdamiz'
                    : _isSuccess
                    ? 'Karta ma\'lumotlari xavfsiz saqlandi'
                    : 'Qaytadan skanerlash uchun kartani yaqinlashtiring',
                style: context.textStyles.bodyLarge?.withColor(
                  Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              if (!_isScanning && !_isSuccess)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _startNFCScanning,
                    child: const Text('Qaytadan urinish'),
                  ),
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanAnimation() {
    if (_isSuccess) {
      return ScaleTransition(
        scale: _successAnimation,
        child: Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.tertiaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_circle,
            size: 100,
            color: Theme.of(context).colorScheme.tertiary,
          ),
        ),
      );
    }

    if (_isScanning) {
      return Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Container(
                width: 200 * _pulseAnimation.value,
                height: 200 * _pulseAnimation.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Container(
                width: 150 * _pulseAnimation.value,
                height: 150 * _pulseAnimation.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
              );
            },
          ),
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.contactless,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      );
    }

    return Container(
      width: 160,
      height: 160,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.error_outline,
        size: 80,
        color: Theme.of(context).colorScheme.error,
      ),
    );
  }
}

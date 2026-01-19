import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nfc_card/theme.dart';
import 'package:nfc_card/services/nfc_service.dart';
import 'package:nfc_card/services/card_service.dart';
import 'package:nfc_card/models/card_info.dart';
import 'package:nfc_card/components/card_item.dart';
import 'package:nfc_card/components/empty_state.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final NFCService _nfcService = NFCService();
  final CardService _cardService = CardService();

  List<CardInfo> _cards = [];
  bool _isLoading = true;
  bool _isNFCAvailable = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      final available = await _nfcService.isNFCAvailable();
      final cards = await _cardService.getScannedCards();

      if (mounted) {
        setState(() {
          _isNFCAvailable = available;
          _cards = cards;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _refreshCards() async {
    try {
      final cards = await _cardService.getScannedCards();
      if (mounted) {
        setState(() => _cards = cards);
      }
    } catch (e) {
      debugPrint('Error refreshing cards: $e');
    }
  }

  void _showNFCScanner() {
    context.push('/scan').then((_) => _refreshCards());
  }

  Future<void> _deleteCard(CardInfo card) async {
    try {
      await _cardService.deleteCard(card.id);
      await _refreshCards();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Karta o\'chirildi'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Xatolik yuz berdi'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: _cards.isEmpty
                  ? EmptyState(
                onScanPressed: _isNFCAvailable ? _showNFCScanner : null,
                isNFCAvailable: _isNFCAvailable,
              )
                  : _buildCardsList(),
            ),
          ],
        ),
      ),
      floatingActionButton: _isNFCAvailable
          ? _buildScanButton(context)
          : null,
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: AppSpacing.paddingLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.credit_card,
                  color: Theme.of(context).colorScheme.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Card Info NFC',
                      style: context.textStyles.headlineMedium?.bold,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'NFC Karta O\'quvchi',
                      style: context.textStyles.bodyMedium?.withColor(
                        Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_cards.isNotEmpty) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.contactless,
                    color: Theme.of(context).colorScheme.secondary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_cards.length} ta karta saqlangan',
                    style: context.textStyles.bodyMedium?.semiBold,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardsList() {
    return ListView.builder(
      padding: AppSpacing.horizontalLg.add(AppSpacing.verticalMd),
      itemCount: _cards.length,
      itemBuilder: (context, index) {
        final card = _cards[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: CardItem(
            card: card,
            onDelete: () => _deleteCard(card),
            onTap: () => context.push('/card-detail', extra: card),
          ),
        );
      },
    );
  }

  Widget _buildScanButton(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: FloatingActionButton.extended(
        onPressed: _showNFCScanner,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        elevation: 0,
        icon: const Icon(Icons.contactless, size: 28),
        label: Text(
          'Karta Skanerlash',
          style: context.textStyles.titleMedium?.semiBold.withColor(
            Theme.of(context).colorScheme.onPrimary,
          ),
        ),
      ),
    );
  }
}

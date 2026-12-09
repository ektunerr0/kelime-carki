import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'instruments.dart';
import 'storage.dart';
import 'theme.dart';

/// Enstrüman görseli. Kilitliyse siyah siluet olarak gösterilir.
class InstrumentImage extends StatelessWidget {
  const InstrumentImage({
    super.key,
    required this.instrument,
    this.locked = false,
  });

  final Instrument instrument;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    Widget fallback(BuildContext _, Object __, StackTrace? ___) => Container(
          color: Colors.white10,
          alignment: Alignment.center,
          child: const Icon(Icons.music_note, color: AppColors.gold, size: 48),
        );
    // Arkada bulanık ve koyulaştırılmış kopya, önde enstrümanın tamamı
    Widget img = Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Image.asset(instrument.asset, fit: BoxFit.cover, errorBuilder: fallback),
        ),
        Container(color: Colors.black.withValues(alpha: 0.25)),
        Padding(
          padding: const EdgeInsets.all(6),
          child: Image.asset(instrument.asset, fit: BoxFit.contain, errorBuilder: fallback),
        ),
      ],
    );
    if (locked) {
      img = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.07, 0.07, 0.07, 0, 0, //
          0.06, 0.06, 0.06, 0, 0,
          0.05, 0.05, 0.05, 0, 0,
          0, 0, 0, 1, 0,
        ]),
        child: img,
      );
    }
    return ClipRect(child: img);
  }
}

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key, required this.storage});
  final GameStorage storage;

  @override
  Widget build(BuildContext context) {
    final unlocked = storage.instrumentsUnlocked;
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              _header(context, unlocked),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: instruments.length,
                  itemBuilder: (context, i) {
                    final ins = instruments[i];
                    final open = i < unlocked;
                    return _card(context, ins, i + 1, open);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, int unlocked) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const Expanded(
            child: Text(
              'ENSTRÜMAN KOLEKSİYONU',
              style: TextStyle(
                color: AppColors.gold,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ),
          Text(
            '$unlocked / ${instruments.length}',
            style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Instrument ins, int stage, bool open) {
    return Material(
      color: Colors.white10,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open
            ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => InstrumentDetailScreen(instrument: ins),
                ))
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'ins-${ins.id}',
                    child: InstrumentImage(instrument: ins, locked: !open),
                  ),
                  if (!open)
                    const Center(
                      child: Icon(Icons.lock, color: Colors.white54, size: 36),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              color: open ? AppColors.gold : Colors.black26,
              child: Column(
                children: [
                  Text(
                    open ? ins.name : '???',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: open ? AppColors.ink : Colors.white60,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    open ? ins.family : '$stage. durak ödülü',
                    style: TextStyle(
                      color: open ? AppColors.ink.withValues(alpha: 0.7) : Colors.white38,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class InstrumentDetailScreen extends StatelessWidget {
  const InstrumentDetailScreen({super.key, required this.instrument});
  final Instrument instrument;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: AspectRatio(
                    aspectRatio: 0.85,
                    child: Hero(
                      tag: 'ins-${instrument.id}',
                      child: InstrumentImage(instrument: instrument),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      instrument.name,
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      instrument.family,
                      style: const TextStyle(color: Colors.white60, fontSize: 15),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      instrument.description,
                      style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.45),
                    ),
                    if (instrument.credit.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Fotoğraf: ${instrument.credit}',
                        style: const TextStyle(color: Colors.white38, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

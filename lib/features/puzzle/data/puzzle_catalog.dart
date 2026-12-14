/// Puzzle sahneleri — tek bir görsel parçalara bölünür.
class PuzzleScene {
  const PuzzleScene({
    required this.id,
    required this.title,
    required this.asset,
    required this.pieceCount,
  });

  final String id;
  final String title;
  final String asset;
  final int pieceCount;
}

abstract final class PuzzleCatalog {
  static const _img = 'assets/curriculum/images';

  /// Panel çizgisi olmayan, tek parça çizimler.
  static const _pictures = <(String id, String title, String file)>[
    ('kedi', 'Kedi', 'cog_kedi.webp'),
    ('araba', 'Araba', 'cog_araba.webp'),
    ('elma', 'Elma', 'cog_elma.webp'),
    ('kopek', 'Köpek', 'cog_kopek.webp'),
    ('kus', 'Kuş', 'cog_kus.webp'),
    ('masa', 'Masa', 'cog_masa.webp'),
    ('muz', 'Muz', 'cog_muz.webp'),
    ('armut', 'Armut', 'cog_armut.webp'),
    ('fil', 'Fil', 'cat_fil.webp'),
    ('balik', 'Balık', 'cat_balik.webp'),
  ];

  static List<PuzzleScene> scenesFor(int pieceCount) {
    final count = switch (pieceCount) {
      4 => 9,
      6 => 10,
      _ => 10,
    };
    final stored = pieceCount == 4 || pieceCount == 6 ? pieceCount : 10;
    return [
      for (var i = 0; i < count; i++)
        PuzzleScene(
          id: 'puzzle_${_pictures[i].$1}_$stored',
          title: _pictures[i].$2,
          asset: '$_img/${_pictures[i].$3}',
          pieceCount: stored,
        ),
    ];
  }

  static PuzzleScene sceneAt(int pieceCount, int index) {
    final all = scenesFor(pieceCount);
    return all[index % all.length];
  }
}

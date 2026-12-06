import 'package:flutter/material.dart';

class CustomGlassNavBar extends StatelessWidget {
  final int currentIndex;
  final bool enableGlass;
  final ValueChanged<int> onTap;

  const CustomGlassNavBar({
    super.key,
    required this.currentIndex,
    required this.enableGlass,
    required this.onTap,
  });

  static const _items = [
    (icon: Icons.home_rounded, label: 'Inicio'),
    (icon: Icons.grid_view_rounded, label: 'Explorar'),
    (icon: Icons.library_music_rounded, label: 'Biblioteca'),
    (icon: Icons.search_rounded, label: 'Buscar'),
  ];

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF5500);

    return SafeArea(
      top: false,
      child: Container(
        height: 62,
        decoration: const BoxDecoration(
          color: Color(0xFF101016),
          border: Border(
            top: BorderSide(color: Colors.white12, width: 0.8),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_items.length, (index) {
            final item = _items[index];
            final isSelected = currentIndex == index;

            return Expanded(
              child: InkWell(
                onTap: () => onTap(index),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      item.icon,
                      size: 20,
                      color: isSelected ? accent : Colors.white54,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: -0.2,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? Colors.white : Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
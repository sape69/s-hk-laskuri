import 'package:flutter/material.dart';

class LaiteHakukentta extends StatelessWidget {
  final TextEditingController controller;
  final String hakusana;
  final ValueChanged<String> onChanged;
  final VoidCallback onTyhjenna;

  const LaiteHakukentta({
    super.key,
    required this.controller,
    required this.hakusana,
    required this.onChanged,
    required this.onTyhjenna,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: 'Hae laitteita nimellä',
        hintText: 'esim. Jääkaappi',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: hakusana.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear),
                tooltip: 'Tyhjennä haku',
                onPressed: onTyhjenna,
              )
            : null,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: onChanged,
    );
  }
}

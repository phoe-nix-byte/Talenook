import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../services/bookstore_service.dart';

/// One store in the nearby list: name, distance, address, and buttons for
/// directions and (for chains that show it online) stock of this book.
class StoreTile extends StatelessWidget {
  const StoreTile({
    required this.store,
    required this.distance,
    required this.selected,
    required this.onTap,
    required this.onOpen,
    required this.directionsUrl,
    this.stockUrl,
    super.key,
  });

  final Bookstore store;
  final String distance;
  final bool selected;
  final Uri directionsUrl;
  final Uri? stockUrl;
  final VoidCallback onTap;
  final void Function(Uri url) onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      store.name,
                      style: text.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(distance, style: text.labelLarge),
                ],
              ),
              if (store.address.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  store.address,
                  style: text.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: () => onOpen(directionsUrl),
                    icon: const Icon(Icons.directions_outlined, size: 18),
                    label: Text(tr(context, 'Directions')),
                  ),
                  if (stockUrl != null)
                    TextButton.icon(
                      onPressed: () => onOpen(stockUrl!),
                      icon: const Icon(Icons.inventory_2_outlined, size: 18),
                      label: Text(tr(context, 'Check stock')),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

part of '../scan_screen.dart';

class _CustomerSuggestionList extends StatelessWidget {
  final List<PartySummary> customers;
  final ValueChanged<PartySummary> onSelected;

  const _CustomerSuggestionList({
    required this.customers,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brandOf(context);
    // The shadow sits outside; the rows ink on the Material that paints the
    // surface, so their tap ripple stays visible.
    return Container(
      constraints: const BoxConstraints(maxHeight: 260),
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdRadius,
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: AppColors.surfaceOf(context),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdRadius,
          side: BorderSide(color: brand, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: brand.withValues(alpha: 0.12),
              child: Row(
                children: [
                  Icon(Icons.people_alt_rounded, size: 16, color: brand),
                  const SizedBox(width: 8),
                  Text(
                    'Existing customer${customers.length == 1 ? '' : 's'} — tap to fill',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: brand,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: customers.length,
                separatorBuilder: (_, index) => Divider(
                  height: 1,
                  indent: 56,
                  color: AppColors.borderOf(context),
                ),
                itemBuilder: (_, index) {
                  final customer = customers[index];
                  return ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 17,
                      backgroundColor: brand,
                      foregroundColor: AppColors.isDark(context)
                          ? Colors.black
                          : Colors.white,
                      child: Text(
                        customer.party.name.trim().isEmpty
                            ? '?'
                            : customer.party.name
                                  .trim()
                                  .substring(0, 1)
                                  .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    title: Text(
                      customer.party.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${_displayPhone(customer.party.phone)} • ${customer.billCount} bill${customer.billCount == 1 ? '' : 's'} • ${rupees(customer.totalBilled)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.check_circle_outline_rounded),
                    onTap: () => onSelected(customer),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _displayPhone(String? phone) {
    if (phone == null) return '';
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      return '+91 ${digits.substring(2, 7)} ${digits.substring(7)}';
    }
    return phone;
  }
}

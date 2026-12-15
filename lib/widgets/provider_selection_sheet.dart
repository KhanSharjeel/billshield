import 'package:flutter/material.dart';
import 'package:billshield/models/electricity_provider.dart';

class ProviderSelectionSheet extends StatefulWidget {
  final String selectedProviderCode;
  final ValueChanged<ElectricityProvider> onProviderSelected;

  const ProviderSelectionSheet({
    super.key,
    required this.selectedProviderCode,
    required this.onProviderSelected,
  });

  static void show({
    required BuildContext context,
    required String selectedProviderCode,
    required ValueChanged<ElectricityProvider> onProviderSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ProviderSelectionSheet(
        selectedProviderCode: selectedProviderCode,
        onProviderSelected: onProviderSelected,
      ),
    );
  }

  @override
  State<ProviderSelectionSheet> createState() => _ProviderSelectionSheetState();
}

class _ProviderSelectionSheetState extends State<ProviderSelectionSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<ElectricityProvider> _filteredProviders = ElectricityProvider.allProviders;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredProviders = ElectricityProvider.allProviders;
      } else {
        _filteredProviders = ElectricityProvider.allProviders.where((p) {
          return p.code.toLowerCase().contains(query) ||
              p.fullName.toLowerCase().contains(query) ||
              p.coverageArea.toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.4,
      maxChildSize: 0.90,
      builder: (ctx, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                children: [
                  Icon(
                    Icons.electric_meter,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Choose your electricity provider',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search IESCO, LESCO, KE, Multan...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => _searchController.clear(),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: _filteredProviders.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 12, endIndent: 12),
                  itemBuilder: (ctx, index) {
                    final provider = _filteredProviders[index];
                    final isSelected = provider.code == widget.selectedProviderCode;

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.primary.withAlpha(25),
                        child: Text(
                          provider.code.substring(0, 1),
                          style: TextStyle(
                            color: isSelected ? Colors.white : theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        '${provider.code} — ${provider.fullName}',
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      subtitle: Text(
                        provider.coverageArea,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: theme.colorScheme.primary,
                            )
                          : null,
                      onTap: () {
                        widget.onProviderSelected(provider);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

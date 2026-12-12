/// Mirrors mk-backend's StorePublic (app/schemas.py).
class MkStore {
  const MkStore({required this.id, required this.slug, required this.name, this.address, this.hours});

  final int id;
  final String slug;
  final String name;
  final String? address;
  final String? hours;

  factory MkStore.fromJson(Map<String, dynamic> json) => MkStore(
        id: json['id'] as int,
        slug: json['slug'] as String,
        name: json['name'] as String,
        address: json['address'] as String?,
        hours: json['hours'] as String?,
      );
}

import '../models/trip.dart';

class PackingSuggestion {
  const PackingSuggestion({
    required this.itemName,
    required this.quantity,
    required this.categorySlug,
    this.notes = '',
  });

  final String itemName;
  final int quantity;
  final String categorySlug;
  final String notes;
}

List<PackingSuggestion> suggestionsForTripType(TripType type) {
  return switch (type) {
    TripType.trekking => const [
      PackingSuggestion(
        itemName: 'Hiking boots',
        quantity: 1,
        categorySlug: 'footwear',
        notes: 'Break in before trip',
      ),
      PackingSuggestion(
        itemName: 'Moisture-wicking socks',
        quantity: 3,
        categorySlug: 'clothing',
        notes: 'Merino wool recommended',
      ),
      PackingSuggestion(
        itemName: 'Rain jacket',
        quantity: 1,
        categorySlug: 'clothing',
        notes: 'Lightweight shell',
      ),
      PackingSuggestion(
        itemName: 'Water bottle',
        quantity: 1,
        categorySlug: 'accessories',
        notes: '1L minimum',
      ),
      PackingSuggestion(
        itemName: 'Headlamp',
        quantity: 1,
        categorySlug: 'tech',
        notes: 'Pack spare batteries',
      ),
      PackingSuggestion(
        itemName: 'First aid kit',
        quantity: 1,
        categorySlug: 'toiletries',
        notes: 'Include blister pads',
      ),
    ],
    TripType.beach => const [
      PackingSuggestion(
        itemName: 'Swimsuit',
        quantity: 2,
        categorySlug: 'clothing',
      ),
      PackingSuggestion(
        itemName: 'Sunscreen SPF 50',
        quantity: 1,
        categorySlug: 'toiletries',
        notes: 'Water-resistant',
      ),
      PackingSuggestion(
        itemName: 'Sunglasses',
        quantity: 1,
        categorySlug: 'accessories',
        notes: 'UV protection',
      ),
      PackingSuggestion(
        itemName: 'Beach towel',
        quantity: 1,
        categorySlug: 'accessories',
      ),
      PackingSuggestion(
        itemName: 'Flip-flops',
        quantity: 1,
        categorySlug: 'footwear',
      ),
      PackingSuggestion(
        itemName: 'Sun hat',
        quantity: 1,
        categorySlug: 'accessories',
      ),
    ],
    TripType.business => const [
      PackingSuggestion(
        itemName: 'Laptop & charger',
        quantity: 1,
        categorySlug: 'tech',
      ),
      PackingSuggestion(
        itemName: 'Dress shirts',
        quantity: 3,
        categorySlug: 'clothing',
      ),
      PackingSuggestion(
        itemName: 'Formal shoes',
        quantity: 1,
        categorySlug: 'footwear',
      ),
      PackingSuggestion(
        itemName: 'Power bank',
        quantity: 1,
        categorySlug: 'tech',
      ),
      PackingSuggestion(
        itemName: 'Travel adapter',
        quantity: 1,
        categorySlug: 'tech',
      ),
      PackingSuggestion(
        itemName: 'ID / Passport',
        quantity: 1,
        categorySlug: 'documents',
      ),
    ],
    TripType.camping => const [
      PackingSuggestion(
        itemName: 'Tent & stakes',
        quantity: 1,
        categorySlug: 'accessories',
      ),
      PackingSuggestion(
        itemName: 'Sleeping bag',
        quantity: 1,
        categorySlug: 'accessories',
      ),
      PackingSuggestion(
        itemName: 'Headlamp',
        quantity: 1,
        categorySlug: 'tech',
        notes: 'With extra batteries',
      ),
      PackingSuggestion(
        itemName: 'Insect repellent',
        quantity: 1,
        categorySlug: 'toiletries',
      ),
      PackingSuggestion(
        itemName: 'First aid kit',
        quantity: 1,
        categorySlug: 'toiletries',
      ),
      PackingSuggestion(
        itemName: 'Camp shoes',
        quantity: 1,
        categorySlug: 'footwear',
      ),
    ],
    TripType.familyVacation => const [
      PackingSuggestion(
        itemName: 'Travel documents',
        quantity: 1,
        categorySlug: 'documents',
        notes: 'Tickets & IDs',
      ),
      PackingSuggestion(
        itemName: 'Phone chargers',
        quantity: 2,
        categorySlug: 'tech',
      ),
      PackingSuggestion(
        itemName: 'First aid kit',
        quantity: 1,
        categorySlug: 'toiletries',
      ),
      PackingSuggestion(
        itemName: 'Daypack',
        quantity: 1,
        categorySlug: 'accessories',
      ),
      PackingSuggestion(
        itemName: 'Comfortable walking shoes',
        quantity: 1,
        categorySlug: 'footwear',
      ),
      PackingSuggestion(
        itemName: 'Casual outfits',
        quantity: 4,
        categorySlug: 'clothing',
      ),
    ],
    TripType.roadTrip => const [
      PackingSuggestion(
        itemName: 'Driver license & registration',
        quantity: 1,
        categorySlug: 'documents',
      ),
      PackingSuggestion(
        itemName: 'Car phone charger',
        quantity: 1,
        categorySlug: 'tech',
      ),
      PackingSuggestion(
        itemName: 'Sunglasses',
        quantity: 1,
        categorySlug: 'accessories',
      ),
      PackingSuggestion(
        itemName: 'Reusable water bottle',
        quantity: 2,
        categorySlug: 'accessories',
      ),
      PackingSuggestion(
        itemName: 'First aid kit',
        quantity: 1,
        categorySlug: 'toiletries',
      ),
      PackingSuggestion(
        itemName: 'Comfortable sneakers',
        quantity: 1,
        categorySlug: 'footwear',
      ),
    ],
    TripType.other => const [
      PackingSuggestion(
        itemName: 'ID / Passport',
        quantity: 1,
        categorySlug: 'documents',
      ),
      PackingSuggestion(
        itemName: 'Phone charger',
        quantity: 1,
        categorySlug: 'tech',
      ),
      PackingSuggestion(
        itemName: 'Toothbrush & toothpaste',
        quantity: 1,
        categorySlug: 'toiletries',
      ),
      PackingSuggestion(
        itemName: 'Change of clothes',
        quantity: 3,
        categorySlug: 'clothing',
      ),
      PackingSuggestion(
        itemName: 'Walking shoes',
        quantity: 1,
        categorySlug: 'footwear',
      ),
    ],
  };
}

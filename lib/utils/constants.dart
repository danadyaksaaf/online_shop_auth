class AppConstants {
  // App Info
  static const String appName = 'Online Shopping';
  static const String appVersion = '1.0.0';

  // API Configuration
  static const String baseUrl = 'https://your-project.firebaseapp.com';

  // Firestore Collections
  static const String usersCollection = 'users';
  static const String productsCollection = 'products';
  static const String ordersCollection = 'orders';
  static const String cartsCollection = 'carts';

  // Firebase Storage Paths
  static const String productImagesPath = 'products';
  static const String profileImagesPath = 'profiles';

  // Default Values
  static const double defaultPadding = 16.0;
  static const double defaultBorderRadius = 8.0;
  static const int defaultImageQuality = 85;

  // Validation Rules
  static const int minPasswordLength = 6;
  static const int maxPasswordLength = 50;
  static const int maxNameLength = 50;
  static const int maxDescriptionLength = 1000;

  // Pagination
  static const int defaultPageSize = 20;
  static const int maxImageCount = 5;

  // Tax and Shipping
  static const double taxRate = 0.10; // 10%
  static const double shippingCost = 10.0;
  static const double freeShippingThreshold = 50.0;

  // Categories
  static const List<String> productCategories = [
    'bags',
    'shoes',
    'accessories',
  ];

  static const List<String> productConditions = [
    'brandNew',
    'used',
    'refurbished',
  ];

  // Payment Methods
  static const List<String> paymentMethods = [
    'creditCard',
    'debitCard',
    'paypal',
    'stripe',
  ];

  // Order Statuses
  static const List<String> orderStatuses = [
    'pending',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  // User Roles
  static const List<String> userRoles = [
    'customer',
    'admin',
  ];

  // Common Sizes for Shoes
  static const List<String> shoeSizes = [
    '5', '5.5', '6', '6.5', '7', '7.5', '8', '8.5', '9', '9.5',
    '10', '10.5', '11', '11.5', '12', '12.5', '13', '14', '15'
  ];

  // Common Sizes for Bags
  static const List<String> bagSizes = [
    'Small', 'Medium', 'Large', 'Extra Large'
  ];

  // Common Colors
  static const List<String> availableColors = [
    'Black', 'White', 'Brown', 'Tan', 'Red', 'Blue', 'Green', 
    'Yellow', 'Pink', 'Purple', 'Gray', 'Navy', 'Beige', 'Gold', 'Silver'
  ];

  // Popular Brands
  static const List<String> popularBrands = [
    'Nike', 'Adidas', 'Louis Vuitton', 'Gucci', 'Chanel', 'Hermès',
    'Prada', 'Coach', 'Michael Kors', 'Kate Spade', 'Tory Burch',
    'Jimmy Choo', 'Manolo Blahnik', 'Christian Louboutin', 'Stuart Weitzman'
  ];

  // Animation Durations
  static const Duration fastAnimation = Duration(milliseconds: 200);
  static const Duration normalAnimation = Duration(milliseconds: 300);
  static const Duration slowAnimation = Duration(milliseconds: 500);

  // Image Placeholder
  static const String placeholderImage = 'https://via.placeholder.com/300x300?text=No+Image';
  
  // Error Messages
  static const String networkError = 'Network error. Please check your connection.';
  static const String serverError = 'Server error. Please try again later.';
  static const String unknownError = 'An unknown error occurred.';
  
  // Success Messages
  static const String loginSuccess = 'Successfully logged in!';
  static const String signupSuccess = 'Account created successfully!';
  static const String orderPlaced = 'Order placed successfully!';
  static const String profileUpdated = 'Profile updated successfully!';
}

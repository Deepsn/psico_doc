import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseController extends ChangeNotifier {
  Future<void> initialize() async {
    await Supabase.initialize(
      url: dotenv.get("SUPABASE_URL"),
      publishableKey: dotenv.get("SUPABASE_PUBLISHABLE_KEY"),
    );
  }
}

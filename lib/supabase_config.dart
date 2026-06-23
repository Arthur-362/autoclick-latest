/// Настройки подключения к Supabase.
///
/// Возьми эти два значения в своём проекте на https://supabase.com/dashboard:
/// Project Settings → API Keys → вкладка "Publishable and secret API keys".
/// - supabaseUrl    — Project Settings → Data API → "Project URL"
/// - supabaseAnonKey — карточка "Publishable key" → значение, начинающееся
///                     на sb_publishable_... (НЕ secret key! secret key
///                     нельзя использовать в мобильном приложении).
///
/// ⚠️ Без заполнения этих двух констант приложение запустится, но
/// все запросы к базе данных будут падать с ошибкой подключения.
library;

const String supabaseUrl = 'https://qlugptatymnltgqjxkgv.supabase.co'; // например: https://xxxxxxxx.supabase.co
const String supabaseAnonKey = 'sb_publishable_VcrX1n18lk8CVa3BtIYn8Q_AweGK1fi'; // sb_publishable_...

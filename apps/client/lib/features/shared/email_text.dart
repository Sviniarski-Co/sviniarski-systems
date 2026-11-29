/// Adres e-mail nie ma spacji, więc w wąskiej kolumnie Flutter łamie go
/// w dowolnym miejscu (nawet po jednej literze). Niewidoczna spacja po „@”
/// daje naturalny punkt łamania: „jan.kowalski@” / „example.com”.
String breakableEmail(String email) => email.replaceFirst('@', '@​');

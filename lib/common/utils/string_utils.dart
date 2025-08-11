/// A simple utility function to capitalize the first letter of a string
/// and make the rest of the letters lowercase.
/// Example: "jOhN dOE" becomes "John doe".
String capitalize(String s) {
  if (s.isEmpty) {
    return '';
  }
  return s[0].toUpperCase() + s.substring(1).toLowerCase();
}
import 'package:expensetracker/screens/in_app_web_view_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('detects PDF URLs with query parameters', () {
    expect(isPdfDocumentUrl('https://example.com/draw.pdf'), isTrue);
    expect(isPdfDocumentUrl('https://example.com/draw.PDF?download=1'), isTrue);
    expect(isPdfDocumentUrl('https://example.com/draw.html'), isFalse);
  });
}

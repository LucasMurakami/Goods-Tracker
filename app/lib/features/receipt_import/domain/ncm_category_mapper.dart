/// Maps Brazilian/Mercosul NCM (8-digit fiscal classification) codes to
/// [AppCategories] keys when product name heuristics alone are not enough
/// (e.g., imported/Japanese/specialist grocery items on NF-e).
class NcmCategoryMapper {
  NcmCategoryMapper._();

  static String? categoryForNcm(String? ncm) {
    if (ncm == null) return null;
    final digits = ncm.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return null;

    final chapter = digits.substring(0, 2);
    final heading = digits.substring(0, 4);
    final subheading = digits.length >= 6 ? digits.substring(0, 6) : '';

    // 1. Frozen
    if (heading == '2105') return 'frozen';

    // 2. Meat & fish
    if (chapter == '02' ||
        chapter == '03' ||
        heading == '1601' ||
        heading == '1602' ||
        heading == '1603' ||
        heading == '1605') {
      return 'meat';
    }

    // 3. Canned & preserves
    if (heading == '1604' || (chapter == '20' && heading != '2009')) {
      return 'canned';
    }

    // 4. Dairy & eggs (0409 is honey -> grains/pantry)
    if (chapter == '04') {
      return heading == '0409' ? 'grains' : 'dairy';
    }
    if (heading == '1517') return 'dairy';

    // 5. Produce
    if (chapter == '07' || chapter == '08') return 'produce';

    // 6. Beverages
    if (heading == '0901' || heading == '0902' || heading == '2009' || chapter == '22') {
      return 'beverages';
    }

    // 7. Condiments, sauces, spices, oils
    if (chapter == '09' ||
        chapter == '15' ||
        heading == '2103' ||
        heading == '2104' ||
        heading == '2501') {
      return 'condiments';
    }

    // 8. Snacks & sweets
    if (heading == '1704' ||
        heading == '1806' ||
        subheading == '190531' ||
        subheading == '190532') {
      return 'snacks';
    }

    // 9. Bakery
    if (heading == '1905') return 'bakery';

    // 10. Grains, pasta, flour & sugar
    if (chapter == '10' ||
        chapter == '11' ||
        heading == '1701' ||
        heading == '1702' ||
        heading == '1902' ||
        heading == '1904') {
      return 'grains';
    }

    // 11. Hygiene & cleaning
    if (chapter == '33' || chapter == '34' || heading == '3808' || heading == '4818') {
      return 'hygiene';
    }

    return null;
  }
}

part of 'main.dart';

String reviewSummary(Store store, String id) {
  final rows = store.reviewsFor(id);
  if (rows.isEmpty) return 'No ratings yet';
  final score =
      rows.fold<int>(0, (sum, r) => sum + (r['stars'] as int)) / rows.length;
  return "${score.toStringAsFixed(1)} / 5  •  ${rows.length} ${rows.length == 1 ? 'rating' : 'ratings'}";
}

class Reviews extends StatelessWidget {
  final String? productId;
  const Reviews({super.key, this.productId});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final id = productId;
    final rows = id != null
        ? s.reviewsFor(id)
        : s.reviews.where((r) => s.admin || r['author'] == s.user);
    return page(
      id != null
          ? 'Customer reviews'
          : s.admin
          ? 'Product reviews'
          : 'My reviews',
      [
        if (id != null) ...[
          panel(
            Column(
              children: [
                photo(s.product(id).image, height: 115),
                gap,
                title(s.product(id).name),
                gap,
                title(reviewSummary(s, id), 17),
              ],
            ),
            color: mint,
          ),
          gap,
          if (!s.canReview(id))
            hint('Customers can review this product after delivery.'),
          gap,
        ],
        if (rows.isEmpty) empty('No reviews yet.', Icons.reviews_outlined),
        for (final r in rows) ...[
          panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (id == null) title(s.product(r['product']).name, 18),
                gap,
                Row(
                  children: [
                    for (int i = 1; i <= 5; i++)
                      Icon(
                        i <= r['stars']
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 25,
                        color: const Color(0xffdd8800),
                      ),
                  ],
                ),
                hint(
                  r['author'] == s.user ? 'Your review' : 'Verified purchase',
                ),
                gap,
                Text(r['comment'], style: const TextStyle(fontSize: 16)),
                if (r['reply'] != '') ...[
                  gap,
                  panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        title('Shop reply', 15),
                        const SizedBox(height: 6),
                        Text(r['reply']),
                      ],
                    ),
                    color: mint,
                  ),
                ],
                if (s.admin || id == null)
                  TextButton(
                    onPressed: () => context.open(
                      ReviewEditor(r['product'], replyTo: s.admin ? r : null),
                    ),
                    child: Text(
                      s.admin
                          ? (r['reply'] == ''
                                ? 'Reply to customer'
                                : 'Edit reply')
                          : 'Edit my review',
                    ),
                  ),
              ],
            ),
          ),
          gap,
        ],
      ],
      bottom: id != null && s.canReview(id)
          ? action(
              s.ownReview(id) == null ? 'Write a review' : 'Edit my review',
              () => context.open(ReviewEditor(id)),
              icon: Icons.edit_outlined,
            )
          : null,
    );
  }
}

class ReviewEditor extends StatefulWidget {
  final String id;
  final Json? replyTo;
  const ReviewEditor(this.id, {super.key, this.replyTo});
  @override
  State<ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends State<ReviewEditor> {
  late final prior = context.store.ownReview(widget.id);
  late int score = prior?['stars'] ?? 0;
  late String message = widget.replyTo?['reply'] ?? prior?['comment'] ?? '';
  @override
  Widget build(BuildContext context) {
    final s = context.store, p = s.product(widget.id), review = widget.replyTo;
    return page(
      review == null ? 'Rate your purchase' : 'Shop reply',
      [
        photo(p.image, height: 145),
        gap,
        Center(child: title(p.name)),
        gap,
        if (review == null) ...[
          Center(child: hint('How was the quality?')),
          Center(
            child: Wrap(
              children: [
                for (int i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: '$i stars',
                    icon: Icon(
                      i <= score
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: const Color(0xffdd8800),
                      size: 31,
                    ),
                    onPressed: () => setState(() => score = i),
                  ),
              ],
            ),
          ),
        ] else
          panel(Text(review['comment']), color: mint),
        gap,
        field(
          review == null ? 'Your review' : 'Reply to customer',
          (v) => message = v,
          initial: message,
          lines: 4,
        ),
        hint('Visible to shoppers on this device. Leave out contact details.'),
      ],
      bottom: action(review == null ? 'Save review' : 'Save reply', () {
        if (message.trim().isEmpty || review == null && score == 0)
          return context.note(
            review == null
                ? 'Select a star rating and add a comment.'
                : 'Write a reply.',
          );
        if (review == null) {
          s.rate(p.id, score, message);
        } else {
          s.reply(review, message);
        }
        context.back();
      }, icon: Icons.check),
    );
  }
}

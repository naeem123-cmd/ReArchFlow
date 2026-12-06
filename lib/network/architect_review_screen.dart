
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ArchitectReviewScreen extends StatefulWidget {
  final String professionalId;
  final String professionalName;
  final String? projectId;

  const ArchitectReviewScreen({
    super.key,
    required this.professionalId,
    required this.professionalName,
    this.projectId,
  });

  @override
  State<ArchitectReviewScreen> createState() =>
      _ArchitectReviewScreenState();
}

class _ArchitectReviewScreenState extends State<ArchitectReviewScreen> {
  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _surface = Color(0xFF191C20);

  final _reviewController = TextEditingController();

  int _rating = 5;
  bool _submitting = false;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: _surface,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _submitReview() async {
    if (_submitting) return;

    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      _message('Review submit karne ke liye login karein.');
      return;
    }

    if (currentUser.uid == widget.professionalId) {
      _message('Aap apne profile ko review nahi kar sakte.');
      return;
    }

    final reviewText = _reviewController.text.trim();

    if (reviewText.length < 10) {
      _message('Review kam se kam 10 characters ka likhein.');
      return;
    }

    if (reviewText.length > 1500) {
      _message('Review 1500 characters se chhota rakhein.');
      return;
    }

    setState(() => _submitting = true);

    try {
      final db = FirebaseFirestore.instance;

      // Reviewer can read their own account profile.
      final reviewerSnapshot =
      await db.collection('users').doc(currentUser.uid).get();

      final reviewerData = reviewerSnapshot.data() ?? {};

      final reviewerName = (
          reviewerData['fullName'] ??
              reviewerData['name'] ??
              currentUser.displayName ??
              ''
      ).toString().trim();

      if (reviewerName.isEmpty) {
        _message('Pehle apni profile mein naam add karein.');
        return;
      }

      // Read the published profile, not the professional's private user data.
      final professionalSnapshot = await db
          .collection('public_profiles')
          .doc(widget.professionalId)
          .get();

      if (!professionalSnapshot.exists ||
          professionalSnapshot.data()?['isPublic'] != true) {
        _message('Ye professional profile ab public nahi hai.');
        return;
      }

      final professionalData = professionalSnapshot.data() ?? {};

      final profession = (
          professionalData['profession'] ??
              ''
      ).toString().trim();

      if (profession.isEmpty) {
        _message('Professional profile abhi complete nahi hai.');
        return;
      }

      // One review per reviewer per professional.
      // Firestore rules must enforce the same restriction.
      final reviewId = '${widget.professionalId}_${currentUser.uid}';

      final reviewRef =
      db.collection('architect_reviews').doc(reviewId);

      final existingReview = await reviewRef.get();

      if (existingReview.exists) {
        _message('Aap is professional ko pehle hi review de chuke hain.');
        return;
      }

      await reviewRef.set({
        'professionalId': widget.professionalId,
        'architectId': widget.professionalId,
        'reviewerId': currentUser.uid,
        'reviewerName': reviewerName,
        'rating': _rating,
        'review': reviewText,
        'comment': reviewText,
        'projectId': widget.projectId,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      _message('Review successfully submit ho gaya.');
      Navigator.pop(context, true);
    } on FirebaseException catch (e) {
      debugPrint('Review submission error: ${e.code} ${e.message}');

      if (e.code == 'permission-denied') {
        _message(
          'Review permission nahi mili. Firestore rules check karein.',
        );
      } else if (e.code == 'unavailable') {
        _message('Network unavailable. Dobara try karein.');
      } else {
        _message('Review submit nahi hua. Dobara try karein.');
      }
    } catch (e) {
      debugPrint('Unexpected review error: $e');
      _message('Review submit karte waqt error aaya.');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Widget _ratingStars() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final selected = index < _rating;

        return IconButton(
          tooltip: '${index + 1} star${index == 0 ? '' : 's'}',
          onPressed: _submitting
              ? null
              : () => setState(() => _rating = index + 1),
          icon: Icon(
            selected
                ? Icons.star_rounded
                : Icons.star_outline_rounded,
            color: _gold,
            size: 38,
          ),
        );
      }),
    );
  }

  String get _ratingLabel {
    switch (_rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very good';
      default:
        return 'Excellent';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        elevation: 0,
        iconTheme: const IconThemeData(color: _ivory),
        title: const Text(
          'Write a Review',
          style: TextStyle(
            color: _ivory,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _gold.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.rate_review_rounded,
                      color: _gold,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Rate your experience',
                      style: TextStyle(
                        color: _ivory,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      widget.professionalName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ratingStars(),
                    Text(
                      _ratingLabel,
                      style: const TextStyle(
                        color: _ivory,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const Text(
                'YOUR REVIEW',
                style: TextStyle(
                  color: _gold,
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _reviewController,
                enabled: !_submitting,
                minLines: 5,
                maxLines: 8,
                maxLength: 1500,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(
                  color: _ivory,
                  fontSize: 14,
                  height: 1.5,
                ),
                decoration: InputDecoration(
                  hintText:
                  'Share your experience, work quality, communication and project delivery...',
                  hintStyle: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                  ),
                  filled: true,
                  fillColor: _surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(
                      color: Color(0xFF34383D),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(
                      color: Color(0xFF34383D),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: _gold),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: _muted,
                      size: 18,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Please share an honest review based on your actual experience. Reviews should not be treated as verified project work unless separately verified.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submitReview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _gold,
                    foregroundColor: const Color(0xFF151515),
                    disabledBackgroundColor:
                    _gold.withValues(alpha: 0.4),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF151515),
                    ),
                  )
                      : const Text(
                    'Submit Review',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/app_media_picker.dart';
import '../application/place_suggestions_providers.dart';
import '../application/suggestion_photo.dart';
import '../domain/place_suggestion.dart';
import 'suggest_photo_step.dart';
import 'suggest_place_details.dart';
import 'suggest_review_step.dart';
import 'suggest_success.dart';
import 'suggestion_action_bar.dart';
import 'suggestion_progress.dart';

/// The three-step suggest-a-place flow: Photo, Details, Review.
class SuggestionForm extends ConsumerStatefulWidget {
  const SuggestionForm({
    super.key,
    required this.owner,
    required this.onOpenMine,
    required this.onOpenPlace,
    this.countyId,
    this.initialName,
  });
  final String owner;
  final int? countyId;
  final String? initialName;
  final VoidCallback onOpenMine;
  final ValueChanged<String> onOpenPlace;
  @override
  ConsumerState<SuggestionForm> createState() => _SuggestionFormState();
}

class _SuggestionFormState extends ConsumerState<SuggestionForm> {
  final _name = TextEditingController(),
      _note = TextEditingController(),
      _help = TextEditingController(),
      _map = TextEditingController();
  final List<SuggestionPhoto> _photos = [];
  int _step = 0;
  int? _county;
  String _type = 'park';
  bool _consent = false, _atPlace = false, _picking = false;
  String? _photoError;
  @override
  void initState() {
    super.initState();
    _county = widget.countyId;
    _name.text = widget.initialName ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _help.dispose();
    _map.dispose();
    super.dispose();
  }

  Future<void> _pick(AppImageSource source) async {
    final room = maxSuggestionPhotos - _photos.length;
    if (room <= 0) return;
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final List<AppPickedImage> picked;
      if (source == AppImageSource.camera) {
        final shot = await AppMediaPicker.pickImage(source: source);
        picked = shot == null ? [] : [shot];
      } else {
        picked = (await AppMediaPicker.pickMultiImage()).take(room).toList();
      }
      for (final file in picked) {
        if (await file.length() > 25 * 1024 * 1024) {
          throw const SuggestionFailure('image_too_large');
        }
        final photo = await prepareSuggestionPhoto(await file.readAsBytes());
        if (mounted) setState(() => _photos.add(photo));
      }
    } on Object catch (e) {
      if (mounted) {
        setState(
          () => _photoError = e is SuggestionFailure
              ? e.message
              : 'Could not open photo. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  bool get _canContinue => switch (_step) {
    0 => _photos.isNotEmpty,
    1 =>
      _name.text.trim().length >= 3 &&
          _county != null &&
          (_map.text.trim().isEmpty || isGoogleMapsLink(_map.text)),
    _ => _consent && _photos.isNotEmpty,
  };

  void _send() => ref
      .read(suggestPlaceControllerProvider(widget.owner).notifier)
      .send(List.of(_photos), {
        'name': _name.text.trim(),
        'type': _type,
        'county_id': _county,
        'note': _note.text.trim(),
        'location_help': _help.text.trim(),
        'map_link': _map.text.trim(),
      }, _atPlace);

  Widget _stepBody(bool busy, Object? failure) => switch (_step) {
    0 => SuggestPhotoStep(
      photos: _photos,
      busy: busy,
      error: _photoError,
      onAdd: _pick,
      onRemove: (i) => setState(() => _photos.removeAt(i)),
      onMakeCover: (i) =>
          setState(() => _photos.insert(0, _photos.removeAt(i))),
    ),
    1 => SuggestPlaceDetails(
      name: _name,
      note: _note,
      locationHelp: _help,
      mapLink: _map,
      type: _type,
      county: _county,
      onType: (v) => setState(() => _type = v),
      onCounty: (v) => setState(() => _county = v),
      onChanged: () => setState(() {}),
    ),
    _ => SuggestReviewStep(
      photos: _photos,
      name: _name.text.trim(),
      typeKey: _type,
      countyId: _county,
      atPlace: _atPlace,
      consent: _consent,
      busy: busy,
      failure: failure,
      onAtPlace: (v) => setState(() => _atPlace = v),
      onConsent: (v) => setState(() => _consent = v),
      onEdit: () => setState(() => _step = 1),
      onOpenPlace: widget.onOpenPlace,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final submission = ref.watch(suggestPlaceControllerProvider(widget.owner));
    final busy = submission.isLoading || _picking;
    if (submission.value == true && !submission.isLoading) {
      return SuggestSuccess(
        name: _name.text.trim(),
        missedPhotos: ref
            .read(suggestPlaceControllerProvider(widget.owner).notifier)
            .missedPhotos,
        onOpenMine: widget.onOpenMine,
        onDone: () => Navigator.of(context).maybePop(),
      );
    }
    final sending = submission.isLoading;
    return PopScope(
      // Back steps backwards until the first step, and never mid-send.
      canPop: !busy && _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy && _step > 0) setState(() => _step--);
      },
      child: Column(
        children: [
          SuggestionProgress(step: _step),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              child: _stepBody(busy, submission.error),
            ),
          ),
          SuggestionActionBar(
            label: _step == 2 ? 'Send for review' : 'Continue',
            busy: sending,
            hint: _step == 0 ? 'Takes about a minute' : null,
            onPressed: busy || !_canContinue
                ? null
                : _step == 2
                ? _send
                : () => setState(() => _step++),
          ),
        ],
      ),
    );
  }
}

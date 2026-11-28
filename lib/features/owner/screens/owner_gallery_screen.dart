import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/photo_picker.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/photo_placeholder.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../gallery/viewmodels/gallery_view_model.dart';

/// Owner: add photos to the salon gallery and delete them.
class OwnerGalleryScreen extends StatefulWidget {
  const OwnerGalleryScreen({super.key});

  @override
  State<OwnerGalleryScreen> createState() => _OwnerGalleryScreenState();
}

class _OwnerGalleryScreenState extends State<OwnerGalleryScreen> {
  bool _uploading = false;

  Future<void> _add() async {
    final vm = context.read<GalleryViewModel>();
    PickedPhoto? photo;
    try {
      photo = await pickPhoto();
    } on PhotoPickException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (photo == null) return;
    setState(() => _uploading = true);
    final error = await vm.add(photo);
    if (!mounted) return;
    setState(() => _uploading = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Photo added to the gallery')));
  }

  Future<void> _delete(int index) async {
    final vm = context.read<GalleryViewModel>();
    final image = vm.images[index];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this photo?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final error = await vm.remove(image);
    if (!mounted) return;
    if (error != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<GalleryViewModel>();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Gallery'),
      ),
      body: Column(
        children: [
          Expanded(
            child: vm.images.isEmpty
                ? Center(
                    child: Text(vm.error ?? 'No photos yet. Add the first one.',
                        style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                    ),
                    itemCount: vm.images.length,
                    itemBuilder: (context, i) => Stack(
                      fit: StackFit.expand,
                      children: [
                        PhotoPlaceholder(radius: 16, seed: i, imageUrl: vm.images[i].url),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => _delete(i),
                              child: const Padding(
                                padding: EdgeInsets.all(7),
                                child: Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SafeArea(
              top: false,
              child: AppButton(
                label: 'Add photo',
                icon: Icons.add_a_photo_outlined,
                loading: _uploading,
                onPressed: _add,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

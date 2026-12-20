import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/providers.dart';
import '../../../domain/entities/user_profile.dart';

class ProfileViewModel extends AsyncNotifier<UserProfile> {
  @override
  Future<UserProfile> build() {
    return ref.read(shopRepositoryProvider).getProfile();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(shopRepositoryProvider).getProfile(),
    );
  }

  Future<void> updateProfile({
    String? fullName,
    String? email,
    String? phone,
  }) async {
    state = await AsyncValue.guard(
      () => ref.read(shopRepositoryProvider).updateProfile(
            fullName: fullName,
            email: email,
            phone: phone,
          ),
    );
  }

  Future<void> addAddress({
    required String label,
    required String line1,
    required String city,
    required String stateName,
    required String postalCode,
    String? phone,
    bool isDefault = false,
  }) async {
    await ref.read(shopRepositoryProvider).addAddress(
          label: label,
          line1: line1,
          city: city,
          state: stateName,
          postalCode: postalCode,
          phone: phone,
          isDefault: isDefault,
        );
    await refresh();
  }

  Future<void> deleteAddress(String addressId) async {
    await ref.read(shopRepositoryProvider).deleteAddress(addressId);
    await refresh();
  }

  Future<void> setDefaultAddress(String addressId) async {
    await ref.read(shopRepositoryProvider).setDefaultAddress(addressId);
    await refresh();
  }
}

final profileViewModelProvider =
    AsyncNotifierProvider<ProfileViewModel, UserProfile>(
  ProfileViewModel.new,
);

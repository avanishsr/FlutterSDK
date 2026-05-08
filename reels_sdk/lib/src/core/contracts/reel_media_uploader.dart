abstract class ReelMediaUploader {
  Future<String> uploadVideoFile(String localVideoPath);

  Future<String> uploadImageFile(String localImagePath);
}

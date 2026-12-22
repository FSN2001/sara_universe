import '../../models/project_item.dart';

abstract class IProjectRepository {
  Future<List<ProjectItem>> getProjects({String? searchQuery, String? category});
  Future<ProjectItem> createProject({
    required String title,
    required String description,
    required List<String> techStack,
    required List<String> teamMembers,
    String? projectUrl,
    String? category,
    int? teamSize,
  });
  Future<ProjectItem> editProject({
    required String projectId,
    String? title,
    String? description,
    List<String>? techStack,
    List<String>? teamMembers,
    String? projectUrl,
    String? category,
    int? teamSize,
  });
  Future<void> deleteProject(String projectId);
  Future<void> toggleProjectInterest(String projectId);
  Future<void> requestToJoinProject(String projectId);
  Future<void> manageJoinRequest({
    required String projectId,
    required String userId,
    required bool accept,
  });
}

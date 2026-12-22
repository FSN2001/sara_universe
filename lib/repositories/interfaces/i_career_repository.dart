import '../../models/job_opportunity.dart';

abstract class ICareerRepository {
  Future<List<JobOpportunity>> getJobOpportunities({
    String? filterType,
    String? searchQuery,
    bool? onlySaved,
  });
  Future<JobOpportunity> postOpportunity({
    required String title,
    required String company,
    required String location,
    required String type,
    required String description,
    required List<String> skillsRequired,
    required String applicationUrl,
    bool hasAlumniReferral = false,
    String? deadline,
    String? workType,
  });
  Future<void> toggleSaveJob(String jobId);
  Future<void> applyToJob(String jobId);
  Future<void> deleteJob(String jobId);
}

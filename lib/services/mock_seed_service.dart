import '../config/app_config.dart';
import '../models/iir_report.dart';
import '../models/role.dart';
import '../models/task.dart';
import '../models/user.dart';

/// Local seeded data store matching the authoritative Qualiflow QMS web app.
/// Used seamlessly when offline or when running without a live backend.
class MockSeedService {
  MockSeedService._internal() {
    _reset();
  }

  static final MockSeedService instance = MockSeedService._internal();

  late List<AppUser> users;
  late Map<String, String> _passwordsByEmail;
  late List<InspectionTask> tasks;

  void _reset() {
    users = [
      AppUser(
        id: 'usr-admin-001',
        name: 'Poovendran Hari',
        email: AppConfig.seededAdminEmail,
        role: QmsRole.administration,
        designation: 'Head of Quality',
        dateOfJoining: '2025-01-10',
        loginAccess: 'Email + Google',
        hasLoggedIn: true,
        isPrimaryAdmin: true,
      ),
      const AppUser(
        id: 'usr-mgr-002',
        name: 'Raghavendra M',
        email: 'raghavendra@sectorqube.com',
        role: QmsRole.qcManager,
        designation: 'Quality Manager',
        dateOfJoining: '2025-02-14',
        hasLoggedIn: true,
      ),
      const AppUser(
        id: 'usr-eng-003',
        name: 'Meenakshi C',
        email: 'meenakshi@sectorqube.com',
        role: QmsRole.qcEngineer,
        designation: 'Senior QC Engineer',
        dateOfJoining: '2025-03-01',
        hasLoggedIn: true,
      ),
      const AppUser(
        id: 'usr-eng-004',
        name: 'Karthik R',
        email: 'karthik@sectorqube.com',
        role: QmsRole.qcEngineer,
        designation: 'Device QC Engineer',
        dateOfJoining: '2025-04-12',
        hasLoggedIn: true,
      ),
      const AppUser(
        id: 'usr-ins-005',
        name: 'Arun Prakash',
        email: 'arun.p@sectorqube.com',
        role: QmsRole.qcInspector,
        designation: 'Shop-Floor Inspector',
        dateOfJoining: '2025-05-19',
        hasLoggedIn: true,
      ),
      const AppUser(
        id: 'usr-ins-006',
        name: 'Divya S',
        email: 'divya.s@sectorqube.com',
        role: QmsRole.qcInspector,
        designation: 'Inward QC Inspector',
        dateOfJoining: '2025-06-08',
        hasLoggedIn: false,
      ),
      const AppUser(
        id: 'usr-ins-007',
        name: 'Suresh K',
        email: 'suresh.k@sectorqube.com',
        role: QmsRole.qcInspector,
        designation: 'Final QC Inspector',
        dateOfJoining: '2025-07-22',
        hasLoggedIn: true,
      ),
      const AppUser(
        id: 'usr-mgr-008',
        name: 'Nandhini V',
        email: 'nandhini@sectorqube.com',
        role: QmsRole.qcManager,
        designation: 'Supplier Quality Lead',
        dateOfJoining: '2025-08-15',
        hasLoggedIn: false,
      ),
    ];

    _passwordsByEmail = {
      AppConfig.seededAdminEmail.toLowerCase(): AppConfig.seededAdminPassword,
      'raghavendra@sectorqube.com': '123456',
      'meenakshi@sectorqube.com': '123456',
      'karthik@sectorqube.com': '123456',
      'arun.p@sectorqube.com': '123456',
      'divya.s@sectorqube.com': '123456',
      'suresh.k@sectorqube.com': '123456',
      'nandhini@sectorqube.com': '123456',
    };

    tasks = [
      InspectionTask(
        id: 'tsk-56163',
        taskCode: 'TSK-56163',
        title: 'Front Panel Weld Assembly',
        category: 'Inward Inspection',
        subCategory: 'Mechanical components Inward',
        priority: 'Medium',
        status: 'In Progress',
        reference: 'IIR/MECH/26-27/0010',
        partName: 'Front Panel Weld Assembly',
        vendorName: 'Kenmech engineering',
        receivedQty: 500,
        assignedToId: 'usr-ins-005',
        assignedToName: 'Arun Prakash',
        assignedById: 'usr-admin-001',
        assignedByName: 'Poovendran Hari',
        dueDate: '2026-12-05',
        progressCompleted: 2,
        progressTotal: 4,
        iirReport: IirReport(
          taskId: 'tsk-56163',
          inspectionDate: '2026-12-01',
          sampledQty: 500,
          acceptedQty: 495,
          rejectedQty: 5,
          disposition: 'Accepted',
          remarks: 'Lot sampled per AQL 1.0; minor burr cleaned on 5 units.',
          parameters: [
            IirParameterRow(
              id: 'p-1',
              parameter: 'Length',
              spec: '240 ± 0.5',
              minVal: '239.5',
              maxVal: '240.5',
              nominal: '240.0',
              instrument: 'Digital Vernier Caliper',
              uom: 'mm',
              sampleCount: 3,
              observations: ['240.1', '239.9', '240.0'],
              isSaved: true,
            ),
          ],
        ),
      ),
      InspectionTask(
        id: 'tsk-56164',
        taskCode: 'TSK-56164',
        title: 'Control Unit Mid-Line Torque & Harness Check',
        category: 'Device Inspection',
        subCategory: 'Intermediate QC',
        priority: 'High',
        status: 'In Progress',
        reference: 'IIR/DEV/26-27/0042',
        deviceModel: 'QF-CTRL-400X',
        serialNumber: 'QF400X-2612-0084',
        firmwareVersion: 'v2.4.1-rc3',
        testRigId: 'RIG-MID-02',
        deviceStage: 'In-Process Assembly',
        assignedToId: 'usr-eng-004',
        assignedToName: 'Karthik R',
        assignedById: 'usr-admin-001',
        assignedByName: 'Poovendran Hari',
        dueDate: '2026-12-02',
        progressCompleted: 1,
        progressTotal: 4,
      ),
      InspectionTask(
        id: 'tsk-56165',
        taskCode: 'TSK-56165',
        title: 'End-of-Line Burn-In & Calibration Verification',
        category: 'Device Inspection',
        subCategory: 'Final QC',
        priority: 'Critical',
        status: 'To Do',
        reference: 'IIR/DEV/26-27/0043',
        deviceModel: 'QF-PRO-900',
        serialNumber: 'QF900-2612-0119',
        firmwareVersion: 'v3.1.0',
        testRigId: 'RIG-EOL-01',
        deviceStage: 'Final Functional QC',
        assignedToId: 'usr-ins-007',
        assignedToName: 'Suresh K',
        assignedById: 'usr-mgr-002',
        assignedByName: 'Raghavendra M',
        dueDate: '2026-12-01',
        progressCompleted: 0,
        progressTotal: 4,
      ),
    ];
  }

  AppUser? authenticate(String email, String password) {
    final normalized = email.trim().toLowerCase();
    final expected = _passwordsByEmail[normalized];
    if (expected == null || expected != password) return null;
    final idx = users.indexWhere((u) => u.email.toLowerCase() == normalized);
    if (idx == -1) return null;
    users[idx] = users[idx].copyWith(hasLoggedIn: true);
    return users[idx];
  }

  void setPassword(String email, String newPassword) {
    _passwordsByEmail[email.trim().toLowerCase()] = newPassword;
  }

  void registerUserPassword(String email, String password) {
    _passwordsByEmail[email.trim().toLowerCase()] = password;
  }
}

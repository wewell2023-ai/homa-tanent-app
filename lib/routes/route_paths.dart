abstract final class RoutePaths {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const joinBuilding = '/buildings/join';
  static const selectUnit = '/onboarding/select-unit';
  static const pendingApproval = '/onboarding/pending';
  static const rejectedApproval = '/onboarding/rejected';
  static const ownerOccupancy = '/onboarding/owner-occupancy/:unitId';
  static const joinHouseholdSelectRole =
      '/onboarding/join-household/select-role';
  static const joinHouseholdWaiting = '/onboarding/join-household/waiting';
  static const home = '/home';
  static const services = '/services';
  static const calendar = '/calendar';
  static const myUnit = '/my-unit';
  static const chat = '/chat'; // legacy; redirects to myUnit
  static const assistant = '/assistant';
  static const serviceCenter = '/service-center';
  static const conversations = '/conversations';
  static String conversationsForType(String type) =>
      '/conversations/type/$type';
  static String createConversation(String type) => '/conversations/new/$type';
  static String conversationDetail(String id) => '/conversations/$id';
  static const units = '/units';
  static const household = '/units/:unitId/household';
  static const ownershipTransfer = '/units/:unitId/ownership-transfer';
  static const householdJoinRequest = '/household/join-request';
  static const requestAccessToUnit = '/request-access-to-unit';
  static const myRequests = '/my-requests';
  static const accessRequests = '/access-requests';
  static String householdJoinRequestPath(String unitId) =>
      '/units/$unitId/household/join-request';
  static String ownershipTransferPath(String unitId) =>
      '/units/$unitId/ownership-transfer';
  static const householdMemberPermissions =
      '/units/:unitId/household/members/:memberId/permissions';
  static const primaryTenantSlot = '/units/:unitId/primary-tenant-slot';
  static const acceptUnitInvite = '/units/accept-invite';
  static const joinUnitInvite = '/join/unit/:token';
  static String joinUnitInvitePath(String token) => '/join/unit/$token';
  static String ownerOccupancyPath(String unitId) =>
      '/onboarding/owner-occupancy/$unitId';
  static String primaryTenantSlotPath(String unitId) =>
      '/units/$unitId/primary-tenant-slot';
  static String householdMemberPermissionsPath({
    required String unitId,
    required String memberId,
  }) => '/units/$unitId/household/members/$memberId/permissions';
  static String loginWithRedirect(String redirectPath) =>
      '$login?redirect=${Uri.encodeComponent(redirectPath)}';
  static const notifications = '/notifications';
  static const notificationSettings = '/notifications/settings';
  static const resourceUnavailable = '/resource-unavailable';
  static const profile = '/profile';
  static const maintenance = '/maintenance';
  static const createMaintenance = '/maintenance/new';
  static const maintenanceDetail = '/maintenance/:id';
  static const announcementsList = '/announcements';
  static const announcementDetail = '/announcements/:id';
  static String announcementDetailPath(String id) => '/announcements/$id';
  static const calendarReminder = '/calendar/reminders/new';
  static const amenities = '/amenities';
  static const amenityDetail = '/amenities/:id';
  static const createReservation = '/amenities/:id/book';
  static const editReservation = '/amenities/reservations/:id/edit';
  static const myReservations = '/amenities/reservations';
  static String editReservationPath(String id) =>
      '/amenities/reservations/$id/edit';
  static const guestSuites = '/guest-suites';
  static const guestSuiteDetail = '/guest-suites/:id';
  static const guestSuiteReserve = '/guest-suites/:id/reserve';
  static const guestSuiteReservationDetail = '/guest-suites/reservations/:id';
  static String guestSuiteDetailPath(String id) => '/guest-suites/$id';
  static String guestSuiteReservePath(String id) => '/guest-suites/$id/reserve';
  static String guestSuiteReservationDetailPath(String id) =>
      '/guest-suites/reservations/$id';
  static const visitorParking = '/visitor-parking';
  static const myParking = '/parking/my';
  static const createVisitorPass = '/visitor-parking/new';
  static const visitorPassDetail = '/visitor-parking/:id';
  static String visitorPassDetailPath(String id) => '/visitor-parking/$id';
  static const billing = '/billing';
  static const billingInvoices = '/billing/invoices';
  static const billingPayments = '/billing/payments';
  static const billingStatements = '/billing/statements';
  static const billingInvoiceDetail = '/billing/invoices/:id';
  static String billingInvoiceDetailPath(String id) => '/billing/invoices/$id';
  static const verifications = '/verifications';
  static const verificationDocuments = '/verification/documents';
  static const verificationProcessing = '/verification/processing/:id';
  static String verificationProcessingPath(String id) =>
      '/verification/processing/$id';
  static const verificationPending = '/verification/pending/:id';
  static String verificationPendingPath(String id) =>
      '/verification/pending/$id';
  static const verificationApproved = '/verification/approved/:id';
  static String verificationApprovedPath(String id) =>
      '/verification/approved/$id';
  static const verificationRejected = '/verification/rejected/:id';
  static String verificationRejectedPath(String id) =>
      '/verification/rejected/$id';
  static const moves = '/moves';
  static const themeStudio = '/theme-studio';

  static const staffHome = '/staff/home';
  static const staffTasks = '/staff/tasks';
  static const staffMessages = '/staff/messages';
  static const staffBuildingOs = '/staff/building-os';
  static const staffProfile = '/staff/profile';
  static String staffTaskDetail(String kind, String id) =>
      '/staff/tasks/$kind/$id';
  static const staffMyDay = '/staff/my-day';
  static const staffPreventiveMaintenance = '/staff/preventive-maintenance';
  static const staffShift = '/staff/shift';
  static const staffPhotos = '/staff/photos';
  static const staffAssetLookup = '/staff/assets/lookup';
  static String staffAssetDetail(String id) => '/staff/assets/$id';
  static const staffContractors = '/staff/contractors';
  static String staffContractorDetail(String id) => '/staff/contractors/$id';
  static const staffInventory = '/staff/inventory';
  static String staffInventoryDetail(String id) => '/staff/inventory/$id';
  static const localAiDebug = '/debug/local-ai';

  static const managerHome = '/manager/home';

  static const lostFound = '/lost-found';
  static const myLostFound = '/my-lost-found';
  static const newLostItem = '/new-lost-item';
  static const newFoundItem = '/new-found-item';
  static const lostFoundDetailPath = '/lost-found/:id';
  static String lostFoundDetail(String id) => '/lost-found/$id';
}

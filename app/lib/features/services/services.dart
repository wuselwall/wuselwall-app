/// The public file of Wetter und Karten, the module `services` (ADR-024): what another
/// module that names `services` under `uses` may import from it, and nothing else. Today
/// the trips do.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;

export 'package:wuselwall/features/services/application/service_actions.dart'
    show serviceActionsProvider;
export 'package:wuselwall/features/services/application/service_providers.dart'
    show
        actingGuardianProvider,
        serviceOffersProvider,
        serviceSetupProvider,
        servicesOnProvider;
export 'package:wuselwall/features/services/application/services_slots.dart'
    show servicesPageSectionSlot;
export 'package:wuselwall/features/services/data/services_repository.dart'
    show servicesRepositoryProvider;
export 'package:wuselwall/features/services/domain/service_models.dart'
    show
        Climate,
        Forecast,
        GeoPlace,
        MapPicture,
        RouteInfo,
        ServiceCapability,
        WeatherCode;

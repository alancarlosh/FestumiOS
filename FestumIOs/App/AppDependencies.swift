import Foundation

struct AppDependencies {
    let authService: any AuthServicing
    let clientServicesService: any ClientServicesServicing
    let clientCartService: any ClientCartServicing
    let clientOrdersService: any ClientOrdersServicing
    let loginUseCase: LoginUseCase
    let registerAccountUseCase: RegisterAccountUseCase
    let loadClientHomeSectionsUseCase: LoadClientHomeSectionsUseCase
    let loadClientServiceDetailUseCase: LoadClientServiceDetailUseCase
    let addServiceToCartUseCase: AddServiceToCartUseCase
    let loadCartItemsUseCase: LoadCartItemsUseCase
    let removeCartItemUseCase: RemoveCartItemUseCase
    let submitCheckoutUseCase: SubmitCheckoutUseCase
    let loadOrdersUseCase: LoadOrdersUseCase
    let loadOrderDetailUseCase: LoadOrderDetailUseCase
    let cancelOrderUseCase: CancelOrderUseCase

    static let live: AppDependencies = {
        let authService = AuthService()
        let clientServicesService = ClientServicesService()
        let clientCartService = ClientCartService()
        let clientOrdersService = ClientOrdersService()

        return AppDependencies(
            authService: authService,
            clientServicesService: clientServicesService,
            clientCartService: clientCartService,
            clientOrdersService: clientOrdersService,
            loginUseCase: LoginUseCase(repository: authService),
            registerAccountUseCase: RegisterAccountUseCase(repository: authService),
            loadClientHomeSectionsUseCase: LoadClientHomeSectionsUseCase(repository: clientServicesService),
            loadClientServiceDetailUseCase: LoadClientServiceDetailUseCase(
                servicesRepository: clientServicesService,
                cartRepository: clientCartService
            ),
            addServiceToCartUseCase: AddServiceToCartUseCase(repository: clientCartService),
            loadCartItemsUseCase: LoadCartItemsUseCase(repository: clientCartService),
            removeCartItemUseCase: RemoveCartItemUseCase(repository: clientCartService),
            submitCheckoutUseCase: SubmitCheckoutUseCase(
                cartRepository: clientCartService,
                ordersRepository: clientOrdersService
            ),
            loadOrdersUseCase: LoadOrdersUseCase(repository: clientOrdersService),
            loadOrderDetailUseCase: LoadOrderDetailUseCase(repository: clientOrdersService),
            cancelOrderUseCase: CancelOrderUseCase(repository: clientOrdersService)
        )
    }()
}

#if DEBUG
extension AppDependencies {
    static let preview: AppDependencies = {
        let authService = MockAuthRepository()
        let clientServicesService = MockClientServicesRepository()
        let clientCartService = MockClientCartRepository()
        let clientOrdersService = MockClientOrdersRepository()

        return AppDependencies(
            authService: authService,
            clientServicesService: clientServicesService,
            clientCartService: clientCartService,
            clientOrdersService: clientOrdersService,
            loginUseCase: LoginUseCase(repository: authService),
            registerAccountUseCase: RegisterAccountUseCase(repository: authService),
            loadClientHomeSectionsUseCase: LoadClientHomeSectionsUseCase(repository: clientServicesService),
            loadClientServiceDetailUseCase: LoadClientServiceDetailUseCase(
                servicesRepository: clientServicesService,
                cartRepository: clientCartService
            ),
            addServiceToCartUseCase: AddServiceToCartUseCase(repository: clientCartService),
            loadCartItemsUseCase: LoadCartItemsUseCase(repository: clientCartService),
            removeCartItemUseCase: RemoveCartItemUseCase(repository: clientCartService),
            submitCheckoutUseCase: SubmitCheckoutUseCase(
                cartRepository: clientCartService,
                ordersRepository: clientOrdersService
            ),
            loadOrdersUseCase: LoadOrdersUseCase(repository: clientOrdersService),
            loadOrderDetailUseCase: LoadOrderDetailUseCase(repository: clientOrdersService),
            cancelOrderUseCase: CancelOrderUseCase(repository: clientOrdersService)
        )
    }()
}
#endif

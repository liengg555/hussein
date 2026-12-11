import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models/generator_models.dart';
import 'screens/account_screen.dart';
import 'screens/auth_onboarding_screen.dart';
import 'screens/resources_screen.dart';
import 'screens/statistics_screen.dart';
import 'screens/subscribers_screen.dart';
import 'services/system_platform_service.dart';
import 'theme/app_theme.dart';
import 'widgets/back_navigation.dart';
import 'widgets/bottom_black_nav.dart';
import 'widgets/modals_and_sheets.dart';
import 'widgets/top_black_bar.dart';

void main() {
  runApp(const DieselGeneratorApp());
  AppTheme.configureSystemBars();
}

class DieselGeneratorApp extends StatelessWidget {
  final OwnerAccountData? initialAccount;

  const DieselGeneratorApp({super.key, this.initialAccount});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مولدة ديزل',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        return MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      home: _AppRootGate(initialAccount: initialAccount),
    );
  }
}

class _AppRootGate extends StatefulWidget {
  final OwnerAccountData? initialAccount;

  const _AppRootGate({this.initialAccount});

  @override
  State<_AppRootGate> createState() => _AppRootGateState();
}

class _AppRootGateState extends State<_AppRootGate> {
  OwnerAccountData? _account;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialAccount != null) {
      _account = widget.initialAccount;
      _loading = false;
    } else {
      _loadSavedAccount();
    }
  }

  Future<void> _loadSavedAccount() async {
    final loaded = await SystemPlatformService.loadOwnerAccount();
    if (!mounted) return;
    setState(() {
      _account = loaded;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(backgroundColor: AppColors.pureBlack);
    }
    final acc = _account;
    if (acc == null || !acc.isRegistered) {
      return NewUserWelcomeScreen(
        onAuthenticated: (newAccount) {
          setState(() => _account = newAccount);
        },
      );
    }
    return GeneratorHomeShell(
      initialAccount: acc,
      onAccountDeleted: () {
        if (!mounted) return;
        setState(() {
          _account = const OwnerAccountData(isRegistered: false);
        });
      },
    );
  }
}

class GeneratorHomeShell extends StatefulWidget {
  final OwnerAccountData? initialAccount;
  final VoidCallback? onAccountDeleted;

  const GeneratorHomeShell({
    super.key,
    this.initialAccount,
    this.onAccountDeleted,
  });

  @override
  State<GeneratorHomeShell> createState() => _GeneratorHomeShellState();
}

class _GeneratorHomeShellState extends State<GeneratorHomeShell>
    with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GeneratorController _controller = GeneratorController();
  final TextEditingController _searchController = TextEditingController();
  int _currentTabIndex = 0;
  final List<bool> _visitedTabs = [true, false, false, false];
  final List<int> _tabHistory = [];
  bool _isRatingDialogShowing = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialAccount != null) {
      _controller.applyInitialOwnerAccount(widget.initialAccount!);
    }
    _controller.onAccountDeleted = widget.onAccountDeleted;
    WidgetsBinding.instance.addObserver(this);
    _controller.refreshNotificationPermission();
    _controller.checkOilDueStatus();
    _controller.restoreFromCloud();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.refreshNotificationPermission();
      _controller.checkOilDueStatus();
      _controller.flushPendingCloudSync();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _controller.saveLocalBackupNow();
      _controller.flushPendingCloudSync();
    }
  }

  void _selectTab(int index) {
    if (_currentTabIndex == index && _visitedTabs[index]) {
      if (index == 2 && _controller.activeResourceSectionId != null) {
        _controller.closeResourceSection();
      }
      return;
    }
    setState(() {
      if (_currentTabIndex != index) {
        _tabHistory.add(_currentTabIndex);
        if (_tabHistory.length > 20) {
          _tabHistory.removeAt(0);
        }
      }
      _currentTabIndex = index;
      _visitedTabs[index] = true;
    });
  }

  bool get _hasActiveFiltersOrHistory =>
      _tabHistory.isNotEmpty ||
      _currentTabIndex != 0 ||
      _controller.activeResourceSectionId != null ||
      _searchController.text.isNotEmpty ||
      _controller.selectedBoard != 0 ||
      _controller.selectedStatusFilter != 'all' ||
      _controller.selectedSort != SubscriberSortBy.none;

  void _handleBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).maybePop();
      return;
    }
    if (_currentTabIndex == 2 && _controller.activeResourceSectionId != null) {
      _controller.closeResourceSection();
      return;
    }
    if (_tabHistory.isNotEmpty) {
      final previousTab = _tabHistory.removeLast();
      setState(() {
        _currentTabIndex = previousTab;
        _visitedTabs[previousTab] = true;
      });
      return;
    }
    if (_currentTabIndex != 0) {
      setState(() => _currentTabIndex = 0);
      return;
    }
    if (_searchController.text.isNotEmpty ||
        _controller.searchQuery.isNotEmpty ||
        _controller.selectedBoard != 0 ||
        _controller.selectedStatusFilter != 'all' ||
        _controller.selectedSort != SubscriberSortBy.none) {
      _searchController.clear();
      _controller.setSearchQuery('');
      _controller.setSelectedBoard(0);
      _controller.setStatusFilter('all');
      _controller.setSortBy(SubscriberSortBy.none);
      setState(() {});
      return;
    }
    SystemNavigator.pop();
  }

  static const List<String> _tabTitles = [
    'المشتركين',
    'احصائيات',
    'الموارد',
    'الحساب',
  ];

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.shouldShowRatingPrompt && !_isRatingDialogShowing) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (!mounted ||
                !_controller.shouldShowRatingPrompt ||
                _isRatingDialogShowing) {
              return;
            }
            _isRatingDialogShowing = true;
            await AppModals.showAppRatingDialog(context, _controller);
            _isRatingDialogShowing = false;
          });
        }

        final activeResSection = (_currentTabIndex == 2 &&
                _controller.activeResourceSectionId != null)
            ? _controller
                .resourceSectionById(_controller.activeResourceSectionId!)
            : null;
        final headerTitle =
            activeResSection?.name ?? _tabTitles[_currentTabIndex];

        return PopScope(
          canPop: !_hasActiveFiltersOrHistory,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _handleBack();
            }
          },
          child: EdgeSwipeBack(
            onBack: _handleBack,
            child: Scaffold(
              key: _scaffoldKey,
              resizeToAvoidBottomInset: false,
              backgroundColor: AppColors.scaffoldBg,
              appBar: TopBlackBar(
                title: headerTitle,
                showSearchAndFilter: _currentTabIndex == 0,
                showBackButton: activeResSection != null,
                searchController: _searchController,
                onSearchChanged: (value) {
                  _controller.setSearchQuery(value);
                  if (_currentTabIndex != 0 && value.trim().isNotEmpty) {
                    _selectTab(0);
                  } else {
                    setState(() {});
                  }
                },
                onClearSearch: () {
                  _searchController.clear();
                  _controller.setSearchQuery('');
                  setState(() {});
                },
                onNotificationsTap: () =>
                    AppModals.showNotificationsSheet(context, _controller),
                onBackTap: _handleBack,
                unreadNotifications: _controller.unreadNotificationsCount,
                selectedBoard: _controller.selectedBoard,
                availableBoards: _controller.availableBoards,
                onBoardSelected: (board) {
                  _controller.setSelectedBoard(board);
                  if (_currentTabIndex != 0) {
                    _selectTab(0);
                  }
                },
                selectedSort: _controller.selectedSort,
                onSortSelected: _controller.setSortBy,
              ),
              body: IndexedStack(
                index: _currentTabIndex,
                children: [
                  SubscribersScreen(
                    controller: _controller,
                    onAddSubscriberTap: () =>
                        AppModals.showAddSubscriberSheet(context, _controller),
                  ),
                  _visitedTabs[1]
                      ? StatisticsScreen(controller: _controller)
                      : const SizedBox.shrink(),
                  _visitedTabs[2]
                      ? ResourcesScreen(controller: _controller)
                      : const SizedBox.shrink(),
                  _visitedTabs[3]
                      ? AccountScreen(
                          controller: _controller,
                          onEditTariffTap: () => AppModals.showEditTariffDialog(
                            context,
                            _controller,
                          ),
                          onOpenHistoryTap: () =>
                              AppModals.showHistorySheet(context, _controller),
                        )
                      : const SizedBox.shrink(),
                ],
              ),
              // Rounded-square sky-blue FAB on bottom-left (Subscribers tab & Resources tab)
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.endFloat,
              floatingActionButton: _currentTabIndex == 0
                  ? SizedBox(
                      width: 58,
                      height: 58,
                      child: FloatingActionButton(
                        onPressed: () => AppModals.showAddSubscriberSheet(
                          context,
                          _controller,
                        ),
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 6,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        tooltip: 'إضافة مشترك جديد',
                        child: const Icon(
                          Icons.person_add_alt_1_rounded,
                          size: 27,
                        ),
                      ),
                    )
                  : _currentTabIndex == 2
                      ? SizedBox(
                          width: 58,
                          height: 58,
                          child: FloatingActionButton(
                            onPressed: () {
                              if (activeResSection != null) {
                                ResourcesScreen.showAddEntryDialog(
                                  context,
                                  _controller,
                                  activeResSection,
                                );
                              } else {
                                ResourcesScreen.showAddNewResourceSectionDialog(
                                  context,
                                  _controller,
                                );
                              }
                            },
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            elevation: 6,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            tooltip: activeResSection != null
                                ? 'اضافة'
                                : 'إضافة مورد جديد',
                            child: const Icon(
                              Icons.add_rounded,
                              size: 30,
                            ),
                          ),
                        )
                      : null,
              bottomNavigationBar: BottomBlackNav(
                currentIndex: _currentTabIndex,
                onTap: _selectTab,
              ),
            ),
          ),
        );
      },
    );
  }
}

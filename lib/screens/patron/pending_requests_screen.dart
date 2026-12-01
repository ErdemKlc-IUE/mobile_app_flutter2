import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/advance_request.dart';
import '../../models/approval_request.dart';
import '../../models/leave_request.dart';
import '../../utils/date_utils.dart';
import '../../widgets/approval_dialog.dart';
import '../../widgets/common_widgets.dart';
import 'approval_list_screen.dart';

/// Bekleyen tüm talepler (yıllık/günlük/saatlik izin + avans) tek listede.
class PendingRequestsScreen extends StatefulWidget {
  const PendingRequestsScreen({super.key});
  @override
  State<PendingRequestsScreen> createState() => _PendingRequestsScreenState();
}

class _Req {
  final String kind; // LeaveType.* değerlerinden biri
  final Object item; // LeaveRequest | AdvanceRequest
  _Req(this.kind, this.item);

  String? get id => item is LeaveRequest
      ? (item as LeaveRequest).id
      : (item as AdvanceRequest).id;

  DateTime? get date => PdksDate.parseDateTime(item is LeaveRequest
      ? (item as LeaveRequest).requestDate
      : (item as AdvanceRequest).requestDate);
}

class _PendingRequestsScreenState extends State<PendingRequestsScreen> {
  static const _kinds = [
    LeaveType.annual,
    LeaveType.daily,
    LeaveType.hourly,
    LeaveType.advance,
  ];

  List<_Req> _all = [];
  String? _kindFilter;
  bool _loading = true;
  String? _error;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final results = <_Req>[];
    final errors = <String>[];
    await Future.wait(_kinds.map((k) async {
      try {
        if (k == LeaveType.advance) {
          final l = await apiService.getPendingAdvanceRequests(
              status: RequestStatus.pending);
          results.addAll(l.map((e) => _Req(k, e)));
        } else {
          final l = await apiService.getPendingLeaveRequests(
              type: k, status: RequestStatus.pending);
          results.addAll(l.map((e) => _Req(k, e)));
        }
      } catch (e) {
        errors.add(apiErrorMessage(e));
      }
    }));
    // En yeni talep en üstte; tarihi okunamayanlar sonda
    results.sort((a, b) {
      final da = a.date, db = b.date;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
    if (!mounted) return;
    setState(() {
      _all = results;
      _error = errors.isEmpty ? null : errors.first;
      _loading = false;
    });
  }

  List<_Req> get _visible => _kindFilter == null
      ? _all
      : _all.where((r) => r.kind == _kindFilter).toList();

  int _count(String? k) =>
      k == null ? _all.length : _all.where((r) => r.kind == k).length;

  String _label(String? k) {
    switch (k) {
      case LeaveType.annual:
        return AppStrings.kindAnnual;
      case LeaveType.daily:
        return AppStrings.kindDaily;
      case LeaveType.hourly:
        return AppStrings.kindHourly;
      case LeaveType.advance:
        return AppStrings.kindAdvance;
      default:
        return AppStrings.kindAll;
    }
  }

  Future<void> _act(_Req r, String action) async {
    final isAdv = r.kind == LeaveType.advance;
    final note = await showApprovalDialog(context,
        approve: action == ApprovalAction.approve, isAdvance: isAdv);
    if (note == null || !mounted) return;
    final req = ApprovalRequest(
        requestId: r.id ?? '',
        requestType: isAdv ? RequestType.advance : RequestType.leave,
        action: action,
        note: note.isEmpty ? null : note);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final resp = action == ApprovalAction.approve
          ? await apiService.approveRequest(req)
          : await apiService.rejectRequest(req);
      if (!mounted) return;
      if (resp.success) {
        setState(() {
          _all.remove(r);
          _changed = true;
        });
        messenger.showSnackBar(SnackBar(
            content: Text(action == ApprovalAction.approve
                ? AppStrings.statusApproved
                : AppStrings.statusRejected)));
      } else {
        messenger.showSnackBar(SnackBar(
            content: Text(resp.message ?? AppStrings.errorSubmitFailed)));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _visible;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, size: 20),
              onPressed: () => Navigator.pop(context, _changed)),
          title: const Text(AppStrings.titlePendingRequests),
        ),
        body: Column(children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.spacingSm, vertical: 8),
              children: [null, ..._kinds].map((k) {
                final sel = _kindFilter == k;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text('${_label(k)} (${_count(k)})'),
                    selected: sel,
                    onSelected: (_) => setState(() => _kindFilter = k),
                  ),
                );
              }).toList(),
            ),
          ),
          if (_error != null && !_loading)
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppDimens.spacingSm),
              child: InlineError(message: _error!, onRetry: _load),
            ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: _loading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary))
                  : list.isEmpty
                      ? ListView(children: const [
                          SizedBox(height: 120),
                          EmptyState(message: AppStrings.emptyPending),
                        ])
                      : ListView.builder(
                          padding: const EdgeInsets.all(AppDimens.spacingSm),
                          itemCount: list.length,
                          itemBuilder: (_, i) {
                            final r = list[i];
                            void onAction(String id, String type, String action,
                                    int idx) =>
                                _act(r, action);
                            if (r.item is AdvanceRequest) {
                              return AdvanceApprovalItem(
                                  it: r.item as AdvanceRequest,
                                  idx: i,
                                  show: true,
                                  onAction: onAction);
                            }
                            return LeaveApprovalItem(
                                it: r.item as LeaveRequest,
                                idx: i,
                                show: true,
                                onAction: onAction);
                          }),
            ),
          ),
        ]),
      ),
    );
  }
}

package com.example.qimo.service;

import com.example.qimo.model.TaxDeclaration;
import com.example.qimo.model.User;
import com.example.qimo.util.AuthContext;
import com.example.qimo.util.Statuses;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public final class TodoService {

    private TodoService() {
    }

    public static Map<String, Object> todos(User user) {
        List<Map<String, Object>> items = new ArrayList<>();
        if (AuthContext.isTaxpayer(user)) {
            long draftCount = DeclarationService.countByStatus(user, Statuses.DECLARATION_DRAFT);
            long rejectedCount = DeclarationService.countByStatus(user, Statuses.DECLARATION_REJECTED);
            UnpaidStats stats = unpaidStats(user);
            addItem(items, "OVERDUE", "逾期未缴税款",
                    "有 " + stats.overdueCount + " 笔已通过申报逾期未缴，欠税 " + money(stats.overdueAmount)
                            + "，应加收滞纳金 " + money(stats.overdueLateFee),
                    stats.overdueCount, "danger", "payments", stats.overdueAmount, stats.overdueLateFee);
            addItem(items, "UNPAID", "待缴款申报",
                    "有 " + stats.nonOverdueCount + " 笔已通过申报待缴款，合计 " + money(stats.unpaidAmount),
                    stats.nonOverdueCount, "warning", "payments", stats.unpaidAmount, null);
            addItem(items, "REJECTED", "驳回待修改",
                    "有 " + rejectedCount + " 笔申报被驳回，请修改后重新提交审核",
                    rejectedCount, "warning", "declarations", null, null);
            addItem(items, "DRAFT", "草稿待提交",
                    "有 " + draftCount + " 笔申报仍为草稿，提交后才进入审核流程",
                    draftCount, "info", "declarations", null, null);
        } else {
            long pendingAuditCount = DeclarationService.countByStatus(user, Statuses.DECLARATION_PENDING);
            UnpaidStats stats = unpaidStats(user);
            addItem(items, "OVERDUE", "逾期未缴申报",
                    "有 " + stats.overdueCount + " 笔申报逾期未缴，欠税 " + money(stats.overdueAmount)
                            + "，应加收滞纳金 " + money(stats.overdueLateFee),
                    stats.overdueCount, "danger", "payments", stats.overdueAmount, stats.overdueLateFee);
            addItem(items, "PENDING_AUDIT", "待审核申报",
                    "有 " + pendingAuditCount + " 笔申报等待审核处理",
                    pendingAuditCount, "warning", "audits", null, null);
            addItem(items, "UNPAID", "待缴款申报",
                    "有 " + stats.nonOverdueCount + " 笔已通过申报待缴款，合计 " + money(stats.unpaidAmount),
                    stats.nonOverdueCount, "info", "payments", stats.unpaidAmount, null);
        }
        long total = 0;
        for (Map<String, Object> item : items) {
            total += ((Number) item.get("count")).longValue();
        }
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("total", total);
        result.put("items", items);
        return result;
    }

    private static UnpaidStats unpaidStats(User user) {
        UnpaidStats stats = new UnpaidStats();
        for (TaxDeclaration declaration : DeclarationService.unpaid(user)) {
            BigDecimal taxAmount = declaration.getTaxAmount() == null ? BigDecimal.ZERO : declaration.getTaxAmount();
            BigDecimal paidAmount = declaration.getPaidAmount() == null ? BigDecimal.ZERO : declaration.getPaidAmount();
            BigDecimal outstanding = taxAmount.subtract(paidAmount);
            if (outstanding.compareTo(BigDecimal.ZERO) <= 0) {
                continue;
            }
            if (declaration.isOverdue()) {
                stats.overdueCount++;
                stats.overdueAmount = stats.overdueAmount.add(outstanding);
                BigDecimal lateFee = declaration.getLateFee() == null ? BigDecimal.ZERO : declaration.getLateFee();
                stats.overdueLateFee = stats.overdueLateFee.add(lateFee);
            } else {
                stats.nonOverdueCount++;
                stats.unpaidAmount = stats.unpaidAmount.add(outstanding);
            }
        }
        return stats;
    }

    private static void addItem(List<Map<String, Object>> items, String type, String title, String detail,
                                long count, String level, String route, BigDecimal amount, BigDecimal lateFee) {
        if (count <= 0) {
            return;
        }
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("id", type);
        item.put("type", type);
        item.put("title", title);
        item.put("detail", detail);
        item.put("count", count);
        item.put("level", level);
        item.put("route", route);
        if (amount != null) {
            item.put("amount", amount.setScale(2, RoundingMode.HALF_UP));
        }
        if (lateFee != null) {
            item.put("lateFee", lateFee.setScale(2, RoundingMode.HALF_UP));
        }
        items.add(item);
    }

    private static String money(BigDecimal value) {
        BigDecimal amount = value == null ? BigDecimal.ZERO : value;
        return "¥ " + amount.setScale(2, RoundingMode.HALF_UP).toPlainString();
    }

    private static final class UnpaidStats {
        private long overdueCount;
        private long nonOverdueCount;
        private BigDecimal overdueAmount = BigDecimal.ZERO;
        private BigDecimal overdueLateFee = BigDecimal.ZERO;
        private BigDecimal unpaidAmount = BigDecimal.ZERO;
    }
}

package com.example.qimo.util;

import com.example.qimo.model.TaxDeclaration;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.time.temporal.ChronoUnit;

public final class TaxRules {

    public static final int PAYMENT_TERM_DAYS = 15;
    public static final BigDecimal LATE_FEE_DAILY_RATE = new BigDecimal("0.0005");

    private TaxRules() {
    }

    public static String dueDate(String periodEnd) {
        if (!SqlUtil.hasText(periodEnd)) {
            return null;
        }
        try {
            return LocalDate.parse(periodEnd.trim()).plusDays(PAYMENT_TERM_DAYS).toString();
        } catch (DateTimeParseException e) {
            return null;
        }
    }

    public static long overdueDays(String dueDate, LocalDate today) {
        if (!SqlUtil.hasText(dueDate) || today == null) {
            return 0;
        }
        try {
            long days = ChronoUnit.DAYS.between(LocalDate.parse(dueDate.trim()), today);
            return Math.max(0, days);
        } catch (DateTimeParseException e) {
            return 0;
        }
    }

    public static BigDecimal lateFee(BigDecimal outstanding, long overdueDays) {
        if (outstanding == null || outstanding.compareTo(BigDecimal.ZERO) <= 0 || overdueDays <= 0) {
            return BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP);
        }
        return outstanding.multiply(LATE_FEE_DAILY_RATE)
                .multiply(BigDecimal.valueOf(overdueDays))
                .setScale(2, RoundingMode.HALF_UP);
    }

    public static void applyOverdue(TaxDeclaration declaration, LocalDate today) {
        if (declaration == null) {
            return;
        }
        String dueDate = dueDate(declaration.getPeriodEnd());
        declaration.setDueDate(dueDate);
        declaration.setOverdue(false);
        declaration.setOverdueDays(0);
        declaration.setLateFee(BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP));
        if (!Statuses.DECLARATION_APPROVED.equals(declaration.getStatus())) {
            return;
        }
        BigDecimal taxAmount = declaration.getTaxAmount() == null ? BigDecimal.ZERO : declaration.getTaxAmount();
        BigDecimal paidAmount = declaration.getPaidAmount() == null ? BigDecimal.ZERO : declaration.getPaidAmount();
        BigDecimal outstanding = taxAmount.subtract(paidAmount);
        if (outstanding.compareTo(BigDecimal.ZERO) <= 0) {
            return;
        }
        long days = overdueDays(dueDate, today);
        if (days > 0) {
            declaration.setOverdue(true);
            declaration.setOverdueDays((int) Math.min(Integer.MAX_VALUE, days));
            declaration.setLateFee(lateFee(outstanding, days));
        }
    }

    public static void applyOverdue(TaxDeclaration declaration) {
        applyOverdue(declaration, LocalDate.now());
    }
}

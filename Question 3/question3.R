# EMPIRICAL FINANCE - ASSIGNMENT 3, QUESTION 3 (Parts 1-6)
# Save in Question 3/; put the Treasury CSV in the sibling data/ folder.
# Run with Rscript "Question 3/question3.R" or source() in RStudio.
# No extra packages required. Outputs: output/q3_results.txt and two PNGs.
# AI disclosure: ChatGPT assisted with the hedge design, code and interpretation.
# Group members must independently reproduce at least one check before submission.

# ---- Setup and data ----------------------------------------------------------
# Resolve the script location even when the working directory is the repo root.
script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
source_paths <- Filter(Negate(is.null), lapply(sys.frames(), function(f) f$ofile))
if (length(source_paths)) {
  here <- dirname(normalizePath(tail(source_paths, 1)[[1]], mustWork = TRUE))
} else if (length(script_arg)) {
  here <- dirname(normalizePath(sub("^--file=", "", script_arg[1]), mustWork = TRUE))
} else {
  here <- getwd()
}
data_names <- c("Treasury_Par_Yield_Curve_2026-09-30.csv",
                "Treasury_Par_Yield_Curve_2026-09-30(1).csv")
data_paths <- file.path(here, "..", "data", data_names)
# Supports running selected lines in RStudio from the repository root as well.
data_paths <- c(data_paths, file.path(getwd(), "data", data_names))
found <- data_paths[file.exists(data_paths)]
if (!length(found)) stop("Place the Treasury CSV in the sibling data folder.")
data_file <- found[1]
out_dir <- file.path(here, "output")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

raw <- read.csv(data_file, check.names = FALSE, stringsAsFactors = FALSE,
                fileEncoding = "UTF-8-BOM")
date_row <- raw[trimws(raw$Date) %in% c("2026-09-30", "09/30/2026", "9/30/2026"), , drop = FALSE]
stopifnot(nrow(date_row) == 1L)
labels <- grep("^[0-9.]+ (Mo|Yr)$", names(raw), value = TRUE)
mat <- as.numeric(sub(" (Mo|Yr)$", "", labels))
mat[grepl(" Mo$", labels)] <- mat[grepl(" Mo$", labels)] / 12
rates <- suppressWarnings(as.numeric(unlist(date_row[labels], use.names = FALSE))) / 100
curve <- na.omit(data.frame(T = mat, yield = rates))
curve <- curve[order(curve$T), ]
get_yield <- function(t) approx(curve$T, curve$yield, xout = t)$y
T <- c(5, 20, 30)
y <- get_yield(T)
stopifnot(all(is.finite(y)), all(y > -1))
long30 <- 10000000
scenarios <- rbind(c(100, 100), c(50, 150), c(150, 50))
rownames(scenarios) <- c("Parallel +100 bp", "Bear steepening", "Bear flattening")
# Annual compounding (Week 3 slides 37-38). Par yields proxy ZCB spot yields.
# This is an explicit classroom approximation, not a bootstrapped spot curve.
# Shocks are instantaneous; face values fixed; no carry/funding/margin P/L.
price <- function(F, rate, t) F / (1 + rate)^t
D <- T / (1 + y)                       # modified duration
C <- T * (T + 1) / (1 + y)^2           # normalized convexity
x <- (T - 5) / 25                      # slope factor loading
money <- function(v) formatC(v, format = "f", digits = 2, big.mark = ",")
# Store output in one text report and print it to the R console at the end.
report <- character()
say <- function(...) report <<- c(report, paste0(...))
heading <- function(s) say("\n", strrep("=", 72), "\n", s, "\n", strrep("=", 72))
table_out <- function(d) report <<- c(report, capture.output(print(d, row.names = FALSE, right = TRUE)))
fmt_table <- function(d) {
  d[] <- lapply(d, function(v) if (is.numeric(v)) money(v) else v)
  table_out(d)
}
# Reprice signed market values at fixed face values for a given shock.
pnl <- function(V, ends) {
  dy <- (ends[1] + (ends[2] - ends[1]) * x) / 10000
  F <- V * (1 + y)^T
  leg <- price(F, y + dy, T) - V
  first <- -V * D * dy
  second <- first + 0.5 * V * C * dy^2
  c(exact = sum(leg), first = sum(first), second = sum(second),
    leg5 = leg[1], leg20 = leg[2], leg30 = leg[3])
}
all_pnl <- function(V, shocks = scenarios) t(apply(shocks, 1, function(s) pnl(V, s)))

say("EMPIRICAL FINANCE ASSIGNMENT 3 - QUESTION 3")
say("Data: ", basename(data_file), " | Valuation date: 2026-09-30")
say("Assumptions: annual compounding, par yields as approximate zero yields,")
say("instantaneous shocks, fixed face values, no carry/funding P/L.")
say("Cash and short proceeds are assumed rate-insensitive over the shock.")
say("The 2026 CSV suffices for the bond-only approach; legacy workbooks unavailable.")

# ---- Q3.1 Yield curve (Week 3 slides 16-18, 27-34) ----------------------------
heading("Q3.1 - Treasury yield curve")
say(sprintf("5Y: %.2f%%; 20Y: %.2f%%; 30Y: %.2f%%.", 100*y[1], 100*y[2], 100*y[3]))
say(if (all(T %in% curve$T)) "All three benchmark yields are directly observed."
    else "Missing benchmark yields are linearly interpolated.")
slope <- (get_yield(10) - get_yield(0.25)) * 10000
chord20 <- y[1] + 0.6 * (y[3] - y[1])
say(sprintf("10Y-3M slope: %+.0f bp; 30Y-5Y slope: %+.0f bp.", slope, (y[3]-y[1])*10000))
say(sprintf("20Y minus 5Y-30Y chord: %+.0f bp; 30Y-20Y: %+.0f bp.",
            (y[2]-chord20)*10000, (y[3]-y[2])*10000))
say("The curve is generally upward-sloping with a mild hump at 20Y and a")
say("small decline towards 30Y. The 20Y yield is above the 5Y-30Y chord,")
say("indicating curvature. Expected future rates and term premia may both")
say("contribute to the positive slope; the curve alone cannot distinguish them.")
png(file.path(out_dir, "q3_yield_curve.png"), width = 1600, height = 900, res = 160)
par(mar = c(4.5, 4.5, 3, 1))
plot(curve$T, 100*curve$yield, type = "n", xlim = c(0, 32),
     ylim = range(100*curve$yield) + c(-0.15, 0.25),
     xlab = "Maturity (years)", ylab = "Par yield (%)",
     main = "US Treasury par-yield curve | 30 Sep 2026")
grid(); lines(curve$T, 100*curve$yield, type = "b", pch = 19, col = "steelblue", lwd = 2)
lines(c(5,30), 100*y[c(1,3)], lty = 2, col = "gray40")
text(T, 100*y, sprintf("%dY: %.2f%%", T, 100*y), pos = 3, cex = 0.85)
legend("bottomright", c("Observed par yields", "5Y-30Y chord"),
       col = c("steelblue", "gray40"), lty = c(1,2), bty = "n")
invisible(dev.off())

# ---- Q3.2 Duration matching (Week 3 slides 37-45) ----------------------------
heading("Q3.2 - Dollar-duration-neutral hedge")
base <- c(-long30 * D[3] / D[1], 0, long30)
say("ZCB Macaulay duration = T; modified duration = T/(1+y).")
say("Set V5*D5 + V30*D30 = 0; V5 = -V30*D30/D5.")
say(sprintf("D5 = %.6f; D30 = %.6f.", D[1], D[3]))
say("Required 5Y position: USD ", money(base[1]), " (short).")
say("A short 5Y gains when yields rise, offsetting the long 30Y loss")
say("to first order under a small parallel yield shift.")
fmt_table(data.frame(Tenor = paste0(T, "Y"), Market_value = base,
                     Modified_duration = D, Signed_DV01 = base*D/10000))
say("Net dollar duration = USD ", money(sum(base*D)), ".")
say("Gross bond exposure = USD ", money(sum(abs(base))), ".")
stopifnot(abs(sum(base*D)) < 0.01)

# ---- Q3.3 Stress tests (Week 3 slides 34, 37-45) ------------------------------
heading("Q3.3 - Exact repricing versus duration approximation")
B <- all_pnl(base)
say("Exact: V_new = V*((1+y)/(1+y+dy))^T; P/L = V_new - V.")
say("First order: sum(-V*Dmod*dy). All P/L values are in USD.")
fmt_table(data.frame(Scenario = rownames(B), P_L_5Y = B[,"leg5"],
                     P_L_30Y = B[,"leg30"], Exact = B[,"exact"], First = B[,"first"]))
say("Parallel: first-order exposures cancel; exact P/L is nonzero.")
say("Steepening: the 30Y loss dominates as the long yield rises more.")
say("Flattening: the 5Y short gain dominates as the short yield rises more.")
say("The baseline hedge is level-neutral, not slope-neutral.")

# ---- Q3.4 Convexity (Week 3 slides 37-39, 45) --------------------------------
heading("Q3.4 - Convexity and second-order approximation")
say("Convexity = (1/P)*d^2P/dy^2 = T*(T+1)/(1+y)^2 for an annual ZCB.")
say("Second order = sum(V*(-Dmod*dy + 0.5*C*dy^2)).")
say(sprintf("5Y convexity = %.6f; 30Y convexity = %.6f.", C[1], C[3]))
say("Net signed dollar convexity: USD ", money(sum(base*C)), ".")
fmt_table(data.frame(Scenario = rownames(B), Exact = B[,"exact"], First = B[,"first"],
                     Second = B[,"second"], Error_first = abs(B[,"exact"]-B[,"first"]),
                     Error_second = abs(B[,"exact"]-B[,"second"])))
say("The long 30Y has more dollar convexity than the short 5Y. Net")
say("convexity is positive, so the large parallel increase produces a gain")
say("despite zero first-order P/L. The second-order approximation improves")
say("accuracy; higher-order effects still remain.")

# ---- Q3.5 Robust hedge (Week 3 slides 34, 42-50) ------------------------------
heading("Q3.5 - AI-proposed revised hedge")
say("AI proposal: keep the $10m long 30Y, add a 20Y ZCB and adjust the 5Y.")
say("Use bonds rather than an option overlay because appropriate bond-option")
say("volatility and pricing inputs are not supplied. Equity-option inputs do")
say("not provide a defensible bond-option valuation.")
say("Assume linear interpolation of scenario shocks: dy(T) = L + S*x(T),")
say("where x(T) = (T-5)/25. This assumption sets the 20Y shocks.")
fmt_table(data.frame(Scenario = rownames(scenarios), BP_5Y = scenarios[,1],
                     BP_20Y = scenarios[,1] + 0.6*(scenarios[,2]-scenarios[,1]),
                     BP_30Y = scenarios[,2]))
say("Full factor neutrality requires sum(V*D) = 0 and sum(V*D*x) = 0.")
full20 <- -long30 * D[3] / (0.6 * D[2])
full5 <- -(long30 * D[3] + full20 * D[2]) / D[1]
full <- c(full5, full20, long30)
say("Full factor hedge (5Y, 20Y, 30Y): USD ", paste(money(full), collapse = "; "), ".")
say("Exact repricing of the full factor hedge still leaves nonlinear residuals.")
say("Let V(a) = (1-a)*V_base + a*V_full, with 0 <= a <= 1.")
say("Constraints: keep 30Y fixed, 20Y short or zero, 5Y long or short,")
say("zero first-order level exposure and gross bond exposure <= $80m.")
say("The cap and interpolation rule are assumed modelling constraints.")
say("Objective: maximise the minimum exact gross P/L across all three scenarios.")
# P/L is affine in a. The lower envelope reaches its maximum at an endpoint
# or at an intersection of two scenario P/L lines. No optimiser package needed.
stopifnot(max(sum(abs(base)), sum(abs(full))) <= 80000000)
F <- all_pnl(full)
p0 <- B[,"exact"]; p1 <- F[,"exact"]; inc <- p1-p0
candidates <- c(0, 1)
for (i in 1:2) for (j in (i+1):3) {
  denom <- inc[i]-inc[j]
  if (abs(denom) > 1e-9) {
    a0 <- (p0[j]-p0[i])/denom
    if (a0 >= 0 && a0 <= 1) candidates <- c(candidates, a0)
  }
}
a <- candidates[which.max(sapply(candidates, function(z) min(p0+z*inc)))]
revised <- base + a*(full-base)
stopifnot(abs(sum(revised*D)) < 0.01, revised[2] <= 0,
          sum(abs(revised)) <= 80000000)
R <- all_pnl(revised)
say(sprintf("Optimal a = %.6f (%.2f%% of the move to full neutrality).", a, 100*a))
fmt_table(data.frame(Tenor = paste0(T,"Y"), Baseline_MV = base, Revised_MV = revised,
                     Revised_face = revised*(1+y)^T))
say("Revised gross exposure: USD ", money(sum(abs(revised))), ".")
say("Revised level dollar duration: USD ", money(sum(revised*D)), ".")
say("Slope dollar duration: USD ", money(sum(base*D*x)), " -> ", money(sum(revised*D*x)), ".")
say(sprintf("Slope exposure reduction: %.2f%%.", 100*(1-abs(sum(revised*D*x)/sum(base*D*x)))))
fmt_table(data.frame(Scenario = rownames(B), Baseline = p0, Full_factor = p1, Revised = R[,"exact"]))
say("Worst baseline P/L: USD ", money(min(p0)), "; worst revised: USD ", money(min(R[,"exact"])), ".")
say("The 20Y short gains when rates rise; the 5Y long offsets excess negative")
say("level duration. All three revised scenario P/L values are positive in")
say("the supplied data. The revised hedge removes the steepening loss but")
say("sacrifices gains in the other scenarios. It reduces downside risk and")
say("P/L dispersion rather than improving raw profit in every scenario.")
say("Results depend on the specified shocks and assumed interpolation.")

# ---- Q3.6 Trading costs (Week 3 slides 45-50; Week 4 slides 9-15) ------------
heading("Q3.6 - Transaction costs and independent-method verification")
cost_bp <- c(1, 3, 5)                  # assumed one-way rates, not market quotes
trade <- revised-base
cost_leg <- abs(trade)*cost_bp/10000
cost <- sum(cost_leg)
net <- R[,"exact"]-cost
say("Assume one-way costs of 1 bp (5Y), 3 bp (20Y), 5 bp (30Y).")
say("Adjustment cost = sum(cost_rate * absolute change in market value).")
fmt_table(data.frame(Tenor = paste0(T,"Y"), Trade_MV = trade, Cost_bp = cost_bp, Cost_USD = cost_leg))
say("Total one-off hedge adjustment cost: USD ", money(cost), ".")
fmt_table(data.frame(Scenario = rownames(B), Baseline = p0, Revised_gross = R[,"exact"], Revised_net = net))
say("Worst revised net P/L: USD ", money(min(net)), ".")
say("Worst-case improvement after costs: USD ", money(min(net)-min(p0)), ".")
say("The existing hedge is the comparison point; its initial cost is sunk.")
say("The 5Y trade covers the old short and establishes a long. The 30Y")
say("holding is unchanged, so no 30Y adjustment cost is incurred.")
say("Under the stated downside-risk objective, the improved protection")
say("justifies the assumed cost. Funding, margin, short availability, liquidity,")
say("unmodelled curve curvature and falling-rate shocks remain risks.")
say("Additional out-of-design stress test: reverse all three rate shocks.")
fmt_table(data.frame(Scenario = paste("Reverse", rownames(B)), Revised_gross = all_pnl(revised, -scenarios)[,"exact"]))

# Independent-method check: direct algebra and numerical central differences.
direct <- -10000000 * 6 * (1+y[1])/(1+y[3])
h <- 0.0001
unit_face <- (1+y)^T
num_D <- (price(unit_face, y-h, T)-price(unit_face, y+h, T))/(2*h)
numerical <- -long30*num_D[3]/num_D[1]
relative_error <- abs(numerical-direct)/abs(direct)
stopifnot(abs(direct-base[1]) < 0.01, relative_error < 0.00001)
say("Verification of AI-generated Q3.2 hedge:")
say(sprintf("Direct: -10m*6*(1+%.4f)/(1+%.4f) = USD %s.", y[1], y[3], money(direct)))
say("Central difference (plus/minus 1 bp): USD ", money(numerical), ".")
say(sprintf("Relative difference: %.6f%%. Both methods agree.", 100*relative_error))
say("Group members should independently repeat the direct calculation with")
say("a calculator before submission. AI checks are not student verification.")
say("AI disclosure: ChatGPT assisted with hedge design, implementation and")
say("interpretation; all cost rates and hedge constraints are assumptions.")

# ---- Save results and plots --------------------------------------------------
png(file.path(out_dir, "q3_scenario_pnl.png"), width = 1600, height = 900, res = 160)
par(mar = c(5, 5, 3, 1))
plot_values <- rbind(p0, R[,"exact"], net)/1e6
barplot(plot_values, beside = TRUE, col = c("steelblue", "gray65", "seagreen3"),
        names.arg = c("Parallel", "Steepening", "Flattening"),
        ylim = range(c(plot_values, 0)) + c(-0.35, 0.45),
        ylab = "Scenario P/L (USD millions)", main = "Original vs revised hedge")
abline(h = 0)
legend("topleft", c("Baseline exact", "Revised gross", "Revised after costs"),
       fill = c("steelblue", "gray65", "seagreen3"), bty = "n", cex = 0.85)
invisible(dev.off())
writeLines(report, file.path(out_dir, "q3_results.txt"), useBytes = TRUE)
cat(paste(report, collapse = "\n"), "\n")
cat("\nOutputs saved to:", normalizePath(out_dir), "\n")

# Empirical Finance – Assignment 3: Duration, Immunization, and Option Pricing

Reproducibility guide for the calculations behind our slides. Question 1 uses Python to analyse the 2011 yield curves; Questions 2 and 3 use R to price options and convertible bonds, construct duration-matched Treasury portfolios and evaluate alternative hedges. The raw inputs are in `Data/`.

## 1. Repository layout

```
.
├── Data/                                         Raw inputs
│   ├── Data_duration_immunization.xlsx             Q1: Treasury yields, Jun and Sep 2011
│   ├── Data_binomial_option_pricing.xlsx           Q2: one-year binomial-tree inputs
│   └── Treasury_Par_Yield_Curve_2026-09-30.csv     Q3: Treasury par yields (14 tenors)
├── Question 1/
│   ├── Emp Finance Assignment 3_Python.py          Q1.1: unhedged 30-year ZCB
│   └── Emp Finance Assignment 3.txt                Saved console output for Q1.1
├── Question 2/
│   └── Assignment 3 Question 2.R                   Q2.1–Q2.2: binomial pricing and conversion
├── Question 3/
│   ├── question3.R                                Q3.1–Q3.6: yield curve and hedge analysis
│   └── output/
│       ├── q3_results.txt                          Numerical results and written answers
│       ├── q3_yield_curve.png                      2026 Treasury par-yield curve
│       └── q3_scenario_pnl.png                     Original and revised hedge P/L
├── emp-finance-assignment-3.Rproj
└── README.md
```


## 2. Requirements

| Part       | Tool     | Needed                                                                |
| ---------- | -------- | --------------------------------------------------------------------- |
| Q1.1       | Python 3 | Standard library only (`math`)                                      |
| Q2.1–Q2.2 | R        | **Base R only** – no additional packages                       |
| Q3.1–Q3.6 | R        | **Base R only** – no additional packages; PNG graphics support |

RStudio is optional but recommended for the R scripts. Neither Excel nor internet access is required to run the code: Q1 and Q2 transcribe their workbook inputs into the scripts, while Q3 reads the supplied CSV directly. No `install.packages()` or `pip install` step is needed.

## 3. How to reproduce

Run the following commands from the repository root (the folder containing `Data/`, `Question 1/`, `Question 2/` and `Question 3/`). The scripts are independent and can be run in any order.

```bash
python "Question 1/Emp Finance Assignment 3_Python.py"
Rscript "Question 2/Assignment 3 Question 2.R"
Rscript "Question 3/question3.R"
```

**Q1** prints its answers to the terminal; it does not itself write the existing TXT file. To regenerate that file:

```bash
python "Question 1/Emp Finance Assignment 3_Python.py" > "Question 1/Emp Finance Assignment 3.txt"
```

**Q2** prints the stock/option trees, option prices, early-exercise nodes, parity check and convertible-bond results. In RStudio the convertible-bond chart appears in the Plots pane; in a normal non-interactive `Rscript` session the default graphics device may write `Rplots.pdf` to the working directory. The code has no explicit plot-export or TXT-export step.

**Q3** automatically creates `Question 3/output/` if necessary, writes the TXT report and both PNG files, and prints the report to the console. Rerunning overwrites the named outputs.

**Important – Q3 working directory and case sensitivity.** The supplied `question3.R` looks for `data/`, but the repository folder is named `Data/`. This normally works on Windows; on a case-sensitive filesystem (e.g. Linux), change the two `file.path()` directory arguments from `"data"` to `"Data"` before running Q3. Do not change the CSV filename or move the raw inputs. Run the complete script rather than selected lines, so its output directory is resolved correctly.

In RStudio, open `emp-finance-assignment-3.Rproj` to set the working directory to the repository root. Run Q1 in the Terminal using the Python command above, and run Q2 and Q3 in the R Console:

```r
source("Question 2/Assignment 3 Question 2.R")
source("Question 3/question3.R")
```

Conventions: Q1 uses continuously compounded yields; Q2 uses an effective annual risk-free rate converted to a per-step rate; Q3 uses annual compounding. Rates in the yield workbooks and Treasury CSV are quoted in percent and converted to decimals for pricing. One basis point (bp) is 0.0001 in decimal yield units.

---

## 4. Question 1 – Duration and immunization (`Question 1/`)

**Input:** sheet `Exercise 2` of `Data/Data_duration_immunization.xlsx`: 11 maturities from 1 month to 30 years, with Treasury yields for 30 Jun 2011, 30 Sep 2011, and an alternative September curve shifted up by 2 percentage points. The Python script hard-codes the June and actual September curves from this workbook and constructs the alternative curve by adding 2 pp.

**Model.** Continuously compounded ZCB price per $1 face value: P(T) = exp(−yT). A $1,000 investment buys F = 1,000/P(30) of face value. After three months, the remaining maturity is 29.75 years. The 29.75-year yield is linearly interpolated between the 20- and 30-year quotes.

| Part                                      | What the code does                                                                                                |
| ----------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| 1.1 – purchase                           | Calculate the June 30 price and face value of the $1,000 long position                                            |
| 1.1 – realized and alternative scenarios | Reprice at the September 30 yields; calculate dollar P/L and holding-period return                                |
| 1.1 – explanation                        | Decompose the loss into carry and the yield-change effect; compare continuous, semi-annual and annual compounding |
| 1.2 – duration-matched hedge             | Required by the assignment but not implemented in the supplied Python script or TXT output                        |

**Expected output (Q1.1):**

| Item                      | Value       |
| ------------------------- | ----------- |
| Initial 30-year yield     | 4.380%      |
| Initial price per $1 face | $0.26874    |
| Face value purchased      | $3,721.03   |
| Remaining maturity        | 29.75 years |

| September 30 scenario |  Yield | Price per $1 face | Position value |                  P/L (return) |
| --------------------- | -----: | ----------------: | -------------: | ----------------------------: |
| Realized curve        | 2.894% |           0.42275 |      $1,573.08 |   **+$573.08 (+57.3%)** |
| Realized curve + 2 pp | 4.894% |           0.23318 |        $867.65 | **−$132.35 (−13.2%)** |

The higher-rate scenario raises the yield by 51.4 bp relative to purchase. With duration 29.75 years, the log-price effect is −15.29%, partly offset by +1.09% carry. The 2 pp shift reduces the position value relative to the realized scenario by a factor of exp(−0.02 × 29.75) = 0.552.

**Robustness to compounding convention:**

| Convention               | Realized P/L | Alternative P/L |
| ------------------------ | -----------: | --------------: |
| Continuous (main answer) |     +$573.08 |       −$132.35 |
| Semi-annual              |     +$560.53 |       −$129.44 |
| Annual                   |     +$548.51 |       −$126.65 |

Output: `Question 1/Emp Finance Assignment 3.txt` (saved terminal output; regenerate using Section 3).

---

## 5. Question 2 – Binomial tree option pricing (`Question 2/Assignment 3 Question 2.R`)

**Input:** sheet `Binomial Tree As You Like It` of `Data/Data_binomial_option_pricing.xlsx`. The R script transcribes the workbook parameters, uses S₀ = 100, and changes the workbook's original strike of 90 to K = 100 as required by the assignment.

### 5.1 Q2.1: European and American call/put pricing

**Model.** Ten periods over one year, constant volatility and no dividends. The recombining Cox–Ross–Rubinstein tree uses u = exp(σ√Δt), d = exp(−σ√Δt), per-period rate r = (1 + r_ann)^Δt − 1, and risk-neutral up probability q = (1 + r − d)/(u − d).

| Parameter                            |                   Value |
| ------------------------------------ | ----------------------: |
| Initial stock price / strike         |               100 / 100 |
| Annual volatility σ                 |                     10% |
| Effective annual risk-free rate      |                      5% |
| Number of steps / time step          |           10 / 0.1 year |
| Up factor u / down factor d          |     1.032128 / 0.968872 |
| Per-period risk-free rate r          | 0.004890938 (0.489094%) |
| Risk-neutral up / down probabilities |     0.569415 / 0.430585 |

| Step                        | Method                                                                                        |
| --------------------------- | --------------------------------------------------------------------------------------------- |
| Stock tree                  | S(t,j) = S₀u^(t−j)d^j, for j down moves at period t                                         |
| Terminal payoff             | Call = max(S − K, 0); put = max(K − S, 0)                                                   |
| European backward induction | Discount the risk-neutral expected value of the two successor nodes by 1 + r                  |
| American backward induction | At every valid pre-expiry node, take the maximum of immediate exercise and continuation value |
| Put–call parity            | Compare C₀ + K/(1+r)^10 with P₀ + S₀                                                       |
| Check                       | Recompute European values by summing the discounted binomial terminal payoffs                 |

**Expected output:**

| Item                                             |      Value |
| ------------------------------------------------ | ---------: |
| European call                                    |     6.6222 |
| European put                                     |     1.8603 |
| American call                                    |     6.6222 |
| American put                                     |     2.4235 |
| American put early-exercise premium              |     0.5632 |
| Early-exercise nodes (call / put, before expiry) |     0 / 21 |
| PV of strike                                     |    95.2381 |
| C₀ + PV(K) = P₀ + S₀                          | 101.860308 |

For the non-dividend-paying call with positive rates, early exercise sacrifices remaining optionality and the interest benefit of delaying payment of the strike. For the put, immediate exercise can be worthwhile when sufficiently in the money. The first such node occurs in period 2 at S = 93.8713: the exercise payoff is 6.1287 and the American continuation value is 6.0292.

### 5.2 Q2.2: Convertible zero-coupon bond

**Model.** A bond pays 100 in period 10 unless the investor elects to convert it into one share at period 5. The plain bond is worth 100/(1+r)^10 = 95.2381 today and 100/(1+r)^5 = 97.5900 at the conversion date. The script values max(S₅, 97.5900) at period 5 and discounts backwards through the tree.

**Expected output:**

| S₀ | Convertible value | CB − plain ZCB | CB − stock |
| --: | ----------------: | --------------: | ----------: |
|  80 |             95.24 |            0.00 |       15.24 |
|  85 |             95.35 |            0.12 |       10.35 |
|  90 |             96.00 |            0.76 |        6.00 |
|  95 |             97.71 |            2.47 |        2.71 |
| 100 |            100.99 |            5.75 |        0.99 |
| 105 |            105.31 |           10.08 |        0.31 |
| 110 |            110.05 |           14.82 |        0.05 |
| 115 |            115.00 |           19.76 |        0.00 |
| 120 |            120.00 |           24.76 |        0.00 |

The convertible is at least as valuable as either the plain bond or the stock in this no-dividend model. CB − ZCB is the conversion option (a period-5 call with strike 97.5900); CB − stock is the corresponding downside protection (a put). The convertible behaves like a bond at low stock prices and like the stock at high stock prices.

Independent-method check: convertible value = plain ZCB value + value of the period-5 European call. The script checks this identity for all nine initial stock prices to a tolerance of 1e-8.

Outputs: console tables for Q2.1–Q2.2 and a line chart comparing convertible, plain ZCB and stock values. No dedicated output files are committed for Q2.

---

## 6. Question 3 – Manage a fixed-income book under yield-curve and optionality risk (`Question 3/question3.R`)

**Input:** `Data/Treasury_Par_Yield_Curve_2026-09-30.csv` (one observation dated 30 Sep 2026, 14 tenors from 1 month to 30 years, yields in percent). The script uses the CSV alone for the bond-only hedge, rather than the two legacy workbooks.

**Important:** the observations are Treasury **par yields**, not bootstrapped zero-coupon spot yields. The analysis uses them as annual-effective zero-yield proxies, so the prices and hedges are classroom approximations. All positions are signed market values in USD; shocks are instantaneous, with fixed face values and no carry, funding or margin P/L. Cash and short-sale proceeds are assumed rate-insensitive over the shock.

### 6.1 Q3.1–Q3.2: Yield curve and dollar-duration matching

| Step               | Method                                                                                               |
| ------------------ | ---------------------------------------------------------------------------------------------------- |
| 3.1                | Parse tenor labels, convert months to years, plot observed yields and linearly interpolate if needed |
| 3.2                | ZCB price P = F/(1+y)^T; Macaulay duration = T; modified duration D = T/(1+y)                        |
| 3.2 – hedge ratio | Fix V₃₀ = $10m and solve V₅D₅ + V₃₀D₃₀ = 0                                                   |

**Expected output:**

| Item                                       |                                 Value |
| ------------------------------------------ | ------------------------------------: |
| 3M / 5Y / 10Y / 20Y / 30Y yields           | 4.20% / 5.09% / 5.29% / 5.68% / 5.64% |
| 10Y − 3M slope                            |                               +109 bp |
| 30Y − 5Y slope                            |                                +55 bp |
| 20Y yield above the straight 5Y–30Y chord |                                +26 bp |
| 30Y − 20Y slope                           |                                −4 bp |
| 5Y / 30Y modified duration                 |                  4.757827 / 28.398334 |
| Required 5Y market value                   |    **−$59,687,618.33 (short)** |
| Signed DV01 (5Y / 30Y)                     |     −$28,398.33 / +$28,398.33 per bp |
| Net dollar duration                        |                                     0 |
| Gross exposure                             |                        $69,687,618.33 |

The curve slopes upward overall, with a mild hump at 20 years. The short 5Y bond gains when yields rise and offsets the long 30Y loss to first order for parallel movements. This is a dollar-duration hedge, not a dollar-value-neutral portfolio.

### 6.2 Q3.3–Q3.4: Scenario repricing and convexity

**Model.** Exact shocked market value = V × [(1+y)/(1+y+Δy)]^T. First-order P/L = −ΣVᵢDᵢΔyᵢ. Second-order P/L adds ½ΣVᵢCᵢ(Δyᵢ)², where Cᵢ = Tᵢ(Tᵢ+1)/(1+yᵢ)².

| Scenario        | 5Y shock | 30Y shock |    Exact P/L | Duration only | Duration + convexity |
| --------------- | -------: | --------: | -----------: | ------------: | -------------------: |
| Parallel        |  +100 bp |   +100 bp |    +$298,384 |            $0 |            +$335,605 |
| Bear steepening |   +50 bp |   +150 bp | −$2,049,204 |  −$2,839,833 |         −$1,922,585 |
| Bear flattening |  +150 bp |    +50 bp |  +$2,762,443 |   +$2,839,833 |          +$2,761,597 |

The 5Y and 30Y normalized convexities are 27.164297 and 833.347551, respectively. Net signed dollar convexity is positive ($6.712bn per squared decimal yield change). This explains the positive exact P/L under a large parallel increase, even though first-order exposure is zero. The second-order approximation improves accuracy in each scenario but does not eliminate higher-order effects. The baseline hedge remains exposed to slope changes.

### 6.3 Q3.5: AI-proposed multi-maturity hedge

**Question:** can a 20-year ZCB, combined with an adjustment of the existing 5Y hedge, improve the worst scenario while retaining the $10m long 30Y position? The bond-only approach avoids an option overlay that would require unsupported bond-option pricing inputs.

**Scenario assumption:** linearly interpolate yield shocks using x(T) = (T−5)/25, so the 20Y shocks are +100, +110 and +90 bp, respectively. A full first-order level/slope hedge solves ΣVᵢDᵢ = 0 and ΣVᵢDᵢxᵢ = 0. The full hedge has a residual nonlinear P/L.

**Selection rule:** interpolate between the baseline portfolio B and the full factor-neutral portfolio H: V(a) = (1−a)B + aH, with 0 ≤ a ≤ 1. Maximize the minimum exact gross P/L across the three specified scenarios. Keep the 30Y position fixed, require the 20Y position to be short or zero, permit either sign for 5Y, retain zero first-order level exposure and cap gross bond exposure at $80m. The cap is an assumed modelling constraint, not a market limit. The code evaluates the endpoints and pairwise intersections of the scenario P/L lines, avoiding an external optimizer.

**Expected output – signed market values (USD):**

| Tenor |        Baseline | Full factor hedge | Selected revised hedge |
| ----- | --------------: | ----------------: | ---------------------: |
| 5Y    | −59,687,618.33 |    +39,791,745.55 |         +28,361,678.71 |
| 20Y   |            0.00 |   −25,009,466.11 |        −22,135,906.63 |
| 30Y   |  +10,000,000.00 |    +10,000,000.00 |         +10,000,000.00 |

Optimal a = 0.885101. The revised hedge retains zero first-order level dollar duration, reduces slope exposure by **88.51%** and lowers gross bond exposure to **$60,497,585.34**. Its worst gross P/L improves from −$2,049,204.27 to +$26,520.97. The improvement is in downside protection, not in raw profit under every scenario.

### 6.4 Q3.6: Transaction costs and hedge evaluation

**Cost assumption:** one-way transaction costs of 1 bp (5Y), 3 bp (20Y) and 5 bp (30Y) on the absolute change in market value. The initial baseline hedge is already in place; its original transaction cost is treated as sunk.

| Tenor           | Change in market value | Cost rate |      Adjustment cost |
| --------------- | ---------------------: | --------: | -------------------: |
| 5Y              |        +$88,049,297.04 |      1 bp |            $8,804.93 |
| 20Y             |       −$22,135,906.63 |      3 bp |            $6,640.77 |
| 30Y             |                  $0.00 |      5 bp |                $0.00 |
| **Total** |                        |           | **$15,445.70** |

**Expected output – scenario comparison:**

| Scenario        | Baseline exact P/L | Revised gross P/L | Revised net P/L |
| --------------- | -----------------: | ----------------: | --------------: |
| Parallel        |       +$298,384.44 |       +$26,520.97 |     +$11,075.27 |
| Bear steepening |    −$2,049,204.27 |       +$26,520.97 |     +$11,075.27 |
| Bear flattening |     +$2,762,443.22 |      +$192,189.28 |    +$176,743.58 |

Worst-case improvement after costs: **$2,060,279.54**. Under the specified worst-case-loss objective, the improvement justifies the assumed one-off cost. It does not prove the hedge is robust to every possible yield movement. The reversed-shock tests produce revised gross P/L of +$54,892.30, +$889,425.55 and −$486,284.80, respectively.

**Independent-method check:** direct hedge ratio = −$10m × 6 × (1+0.0509)/(1+0.0564) = −$59,687,618.33. A central finite difference using ±1 bp gives −$59,687,702.97, a relative difference of 0.000142%.

Outputs (in `Question 3/output/`): `q3_results.txt`, `q3_yield_curve.png`, `q3_scenario_pnl.png`. The TXT includes the full leg-level repricing, approximation errors, hedge positions, face values, transaction costs, reversed scenarios and AI disclosure.

---

## 7. Notes and known limitations

* **Q1.2 is missing from the supplied snapshot.** Q1's Python code and saved results cover Q1.1 only. The 2011 duration-matched hedge, two hedged September repricings and non-parallel loss scenario still need to be supplied for full assignment reproducibility.
* **Different compounding conventions.** Q1 uses continuous compounding (with two sensitivity alternatives), Q2 uses effective annual-to-period conversion, and Q3 uses annual compounding. These are explicitly retained rather than silently harmonized.
* **Workbook input handling.** Q1 and Q2 use hard-coded values matching their respective workbooks, not direct spreadsheet reads. Editing either workbook alone will not change the script results. Q3's report contains the historical statement that the legacy workbooks were unavailable; both are now present in `Data/`, although neither is used by the Q3 bond-only model.
* **Q2 output and tree display.** Q2 has no explicit file-export step. Its `stock_tree()` function fills the entire stock matrix, including entries with more down moves than elapsed periods; only j ≤ t are valid tree nodes. Option pricing uses the valid nodes, so this display issue does not affect the reported prices.
* **Q3 path case.** The source uses `data/` while the actual repository uses `Data/`. See Section 3 for the case-sensitive filesystem workaround.
* **Q3 par-yield proxy and stress-test design.** No spot-curve bootstrapping is performed; shock interpolation at 20Y, cost rates and gross exposure cap are assumptions. The selected hedge is optimized on the three specified rising-rate scenarios, not on an independent historical sample. Funding, short availability, margin, bid–ask variation and additional curvature exposures are omitted; reversed shocks illustrate residual risk. The gross P/L objective is optimized before transaction costs, not after them.
* **Verification scope.** The supplied repository does not contain the final presentation or a record of a group member's manual calculation. The checks below support numerical reproducibility but do not establish completion of the required student verification or any AI use beyond that documented here.

## 8. How the results were checked

* Q1's Python script was re-run from the supplied repository snapshot. Its console output matches the saved `Emp Finance Assignment 3.txt` (ignoring line-ending differences). The June and September yields were compared with the corresponding workbook rows.
* Q2's workbook parameters and initial stock value were inspected. A separate Python implementation of the 10-step backward induction reproduces the European and American prices, 21 American put exercise nodes and the first early-exercise comparison in Section 5. The convertible values were independently recomputed as a plain bond plus a five-step call for all nine initial stock prices.
* Q3's calculations were independently recomputed in Python using the supplied CSV yields and the same stated annual-compounding convention. The baseline hedge, all three exact/first-/second-order P/L values, selected hedge ratio and positions, and transaction costs match the committed TXT results to the displayed precision. In particular, a = 0.885101 and the adjustment cost is $15,445.70.
* Built-in R checks: Q2 asserts the no-arbitrage inequality d < 1+r < u, agreement of terminal-distribution and backward-induction European prices, and the convertible decomposition (`stopifnot`, tolerance 1e-8 for prices). Q3 checks valid data, zero net dollar duration, gross exposure limits, hedge sign constraints and agreement between direct and finite-difference hedge ratios (relative tolerance 1e-5).
* **Runtime verification limit:** R was not available in the README review environment; the two R scripts were inspected and their key numerical results independently recomputed, but the R scripts and graphics were not rerun. The Q3 output files were supplied in the repository snapshot.
* **Student check before submission:** independently enter −10,000,000 × (30/1.0564)/(5/1.0509) in a calculator to obtain −59,687,618.33. Confirm that the long 30Y and short 5Y dollar durations cancel. Record the actual verification in the submission appendix.

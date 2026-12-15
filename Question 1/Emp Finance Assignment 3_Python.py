"""
Q1.1  A bet without duration matching
Buy $1,000 of a 30-year zero-coupon bond on 30 Jun 2011, revalue on 30 Sep 2011.

Data: Data_duration_immunization.xlsx (sheet "Exercise 2"), yields in % p.a.
Convention: continuous compounding, P(T) = exp(-y * T) per $1 face.
"""
import math

# ---- 1. Yield curves from the workbook (maturities in years, yields in %) ----
mats = [1/12, 3/12, 6/12, 1, 2, 3, 5, 7, 10, 20, 30]
jun30 = [0.01, 0.03, 0.10, 0.19, 0.45, 0.81, 1.76, 2.50, 3.18, 4.09, 4.38]
sep30 = [0.02, 0.02, 0.06, 0.13, 0.25, 0.42, 0.96, 1.43, 1.92, 2.66, 2.90]
sep30_up2 = [y + 2 for y in sep30]          # "Alternative Scenario" = actual + 2pp


def interp(T, mats, ylds):
    """Linear interpolation of the yield curve at maturity T (years)."""
    for i in range(len(mats) - 1):
        if mats[i] <= T <= mats[i + 1]:
            w = (T - mats[i]) / (mats[i + 1] - mats[i])
            return ylds[i] + w * (ylds[i + 1] - ylds[i])
    raise ValueError("T outside curve")


def zcb_price(y_pct, T):
    """Price of $1 face ZCB, continuous compounding."""
    return math.exp(-y_pct / 100 * T)


# ---- 2. Purchase on 30 Jun 2011 ----
T0 = 30.0
y0 = jun30[-1]                       # 30-yr yield = 4.38%
P0 = zcb_price(y0, T0)
investment = 1000.0
face = investment / P0               # face value bought

print("=== Purchase, 30 Jun 2011 ===")
print(f"30-yr yield           y0 = {y0:.3f}%")
print(f"Price per $1 face     P0 = exp(-{y0/100:.4f} x {T0:.0f}) = {P0:.5f}")
print(f"Face value bought        = 1000 / {P0:.5f} = ${face:,.2f}")

# ---- 3. Revalue on 30 Sep 2011 (3 months later -> 29.75 yrs left) ----
T1 = T0 - 0.25
print(f"\nRemaining maturity on 30 Sep: T1 = {T1} years")

results = {}
for name, curve in [("Realized Sep-30 curve", sep30),
                    ("Sep-30 curve + 2pp", sep30_up2)]:
    y1 = interp(T1, mats, curve)
    P1 = zcb_price(y1, T1)
    value = face * P1
    pnl = value - investment
    results[name] = pnl
    print(f"\n=== {name} ===")
    print(f"Interpolated yield y1 = {curve[-2]:.2f} + ({curve[-1]:.2f}-{curve[-2]:.2f})"
          f" x 9.75/10 = {y1:.4f}%")
    print(f"Price per $1 face  P1 = exp(-{y1/100:.5f} x {T1}) = {P1:.5f}")
    print(f"Position value        = {face:,.2f} x {P1:.5f} = ${value:,.2f}")
    print(f"Profit / loss         = ${pnl:,.2f}  ({pnl/investment:+.1%})")

# ---- 4. Why scenario 2 loses: duration decomposition ----
D = T1                               # duration of a ZCB = its maturity
y_up = interp(T1, mats, sep30_up2)
dy = (y_up - y0) / 100
carry = y0 / 100 * 0.25
price_effect = -D * dy
print("\n=== Duration check (scenario 2) ===")
print(f"Duration of ZCB          D = {D} years  -> ~{D:.0f}% price change per 1pp")
print(f"Yield change vs purchase dy = {y_up:.3f}% - {y0:.2f}% = {dy*100:+.3f}pp")
print(f"Price effect   -D x dy      = {price_effect:+.2%}")
print(f"Carry (3m at 4.38%)         = {carry:+.2%}")
print(f"Approx return exp(sum)-1    = {math.exp(carry + price_effect) - 1:+.2%}")
print(f"Value ratio scen2/scen1     = exp(-0.02 x {T1}) = {math.exp(-0.02*T1):.3f}")

# ---- 5. Robustness: other compounding conventions ----
print("\n=== Robustness: compounding convention ===")
conv = {"continuous": lambda y, T: math.exp(-y * T),
        "semi-annual": lambda y, T: (1 + y / 2) ** (-2 * T),
        "annual": lambda y, T: (1 + y) ** (-T)}
for cname, f in conv.items():
    fc = 1000 / f(y0 / 100, T0)
    out = [fc * f(interp(T1, mats, c) / 100, T1) - 1000 for c in (sep30, sep30_up2)]
    print(f"{cname:12s}: realized {out[0]:+8.2f}   +2pp {out[1]:+8.2f}")

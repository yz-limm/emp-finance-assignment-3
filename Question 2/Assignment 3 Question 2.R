sigma <- 0.10
N <- 10
dt <- 1 / N
r_ann <- 0.05
S0 <- 100
K <- 100

u <- exp(sigma * sqrt(dt))
d <- exp(-sigma * sqrt(dt))
r <- (1 + r_ann)^dt - 1
q <- (1 + r - d) / (u - d)
disc <- 1 / (1 + r)
stopifnot(d < 1 + r, 1 + r < u)
cat(sprintf("u = %.6f d = %.6f r = %.6f q = %.6f 1-q = %.6f\n", u, d, r, q, 1 - q))

stock_tree <- function(S0, n) {
  S <- matrix(NA_real_, n + 1, n + 1, dimnames = list(down = 0:n, t = 0:n))
  for (t in 0:n) for (j in 0:n) S[j + 1, t + 1] <- S0 * u^(t - j) * d^j
  S
}

S <- stock_tree(S0, N)

price_option <- function(S, K, type = c("call", "put"), american = FALSE) {
  type <- match.arg(type)
  n <- ncol(S) - 1
  payoff <- function(s) if (type == "call") pmax(s - K, 0) else pmax(K - s, 0)
  V <- matrix(NA_real_, n + 1, n + 1, dimnames = dimnames(S))
  EX <- matrix(FALSE, n + 1, n + 1, dimnames = dimnames(S))
  V[, n + 1] <- payoff(S[, n + 1])
  for (t in (n - 1):0) {
    for (j in 0:t) {
      cont <- disc * (q * V[j + 1, t + 2] + (1 - q) * V[j + 2, t + 2])
      ex <- payoff(S[j + 1, t + 1])
      if (american && ex > cont + 1e-10) {
        V[j + 1, t + 1] <- ex
        EX[j + 1, t + 1] <- TRUE
      } else {
        V[j + 1, t + 1] <- cont
      }
    }
  }
  list(price = V[1, 1], V = V, EX = EX)
}

show_tree <- function(M, title) {
  cat("\n---", title, "---\n")
  out <- ifelse(is.na(M), "", sprintf("%.4f", M))
  dimnames(out) <- dimnames(M)
  print(out, quote = FALSE, right = TRUE)
}

eur_call <- price_option(S, K, "call")
eur_put <- price_option(S, K, "put")
show_tree(S, "Stock price")
show_tree(eur_call$V, "European call")
show_tree(eur_put$V, "European put")
cat(sprintf("\nEuropean call = %.4f\nEuropean put = %.4f\n", eur_call$price, eur_put$price))

am_call <- price_option(S, K, "call", american = TRUE)
am_put <- price_option(S, K, "put", american = TRUE)
cat(sprintf("\nAmerican call = %.4f (premium %.4f, early-exercise nodes %d)\n", am_call$price, am_call$price - eur_call$price, sum(am_call$EX)))
cat(sprintf("American put = %.4f (premium %.4f, early-exercise nodes %d)\n", am_put$price, am_put$price - eur_put$price, sum(am_put$EX)))
show_tree(am_put$V, "American put")

nodes <- which(am_put$EX, arr.ind = TRUE)
ex_tab <- data.frame(t = nodes[, 2] - 1, down_moves = nodes[, 1] - 1, S = S[nodes], exercise = K - S[nodes], hold = eur_put$V[nodes] * NA)
for (i in seq_len(nrow(ex_tab))) {
  t <- ex_tab$t[i]
  j <- ex_tab$down_moves[i]
  ex_tab$hold[i] <- disc * (q * am_put$V[j + 1, t + 2] + (1 - q) * am_put$V[j + 2, t + 2])
}
cat("\nAmerican put: nodes where exercising beats holding\n")
print(ex_tab[order(ex_tab$t, ex_tab$down_moves), ], row.names = FALSE, digits = 6)

pv_K <- K / (1 + r)^N
lhs <- eur_call$price + pv_K
rhs <- eur_put$price + S0
cat(sprintf("\nPV(K) = %.4f\nC + PV(K) = %.6f\nP + S0 = %.6f\ndifference = %.2e\n", pv_K, lhs, rhs, lhs - rhs))

k <- 0:N
ST <- S0 * u^k * d^(N - k)
pr <- dbinom(k, N, q)
chk_call <- sum(pr * pmax(ST - K, 0)) / (1 + r)^N
chk_put <- sum(pr * pmax(K - ST, 0)) / (1 + r)^N
cat(sprintf("\nCheck: call = %.4f, put = %.4f\n", chk_call, chk_put))
stopifnot(abs(chk_call - eur_call$price) < 1e-8, abs(chk_put - eur_put$price) < 1e-8)

face <- 100
T_conv <- 5
bond_at_5 <- face / (1 + r)^(N - T_conv)
zcb0 <- face / (1 + r)^N
cat(sprintf("\nBond value at t=5 = %.4f\nPlain ZCB at t=0 = %.4f\n", bond_at_5, zcb0))

price_convertible <- function(S0) {
  S5 <- stock_tree(S0, T_conv)
  V <- pmax(S5[, T_conv + 1], bond_at_5)
  for (t in (T_conv - 1):0) {
    V <- disc * (q * V[1:(t + 1)] + (1 - q) * V[2:(t + 2)])
  }
  unname(V)
}

S0_grid <- seq(80, 120, 5)
cb <- sapply(S0_grid, price_convertible)
res <- data.frame(S0 = S0_grid, Convertible = cb, ZCB = zcb0, CB_minus_ZCB = cb - zcb0, CB_minus_Stock = cb - S0_grid)
cat("\n")
print(res, row.names = FALSE)

k5 <- T_conv:0
d5 <- data.frame(up_moves = k5, S5 = 100 * u^k5 * d^(T_conv - k5), prob = dbinom(k5, T_conv, q))
d5$value <- pmax(d5$S5, bond_at_5)
d5$decision <- ifelse(d5$S5 > bond_at_5, "convert", "keep bond")
cat("\n")
print(d5, row.names = FALSE, digits = 6)

chk_cb <- sapply(S0_grid, function(s) {
  zcb0 + price_option(stock_tree(s, T_conv), bond_at_5, "call")$price
})
stopifnot(max(abs(chk_cb - cb)) < 1e-8)
cat("\nDecomposition check passed.\n")

plot_cb <- function() {
  plot(S0_grid, cb, type = "b", pch = 19, col = "blue", ylim = range(c(cb, S0_grid, zcb0)), xlab = "Initial stock price S0", ylab = "Time-0 value", main = "Convertible ZCB vs plain ZCB and stock")
  lines(S0_grid, rep(zcb0, length(S0_grid)), lty = 2, col = "darkgreen", lwd = 2)
  lines(S0_grid, S0_grid, lty = 3, col = "red", lwd = 2)
  legend("topleft", c("Convertible", "Plain ZCB", "Stock"), col = c("blue", "darkgreen", "red"), lty = c(1, 2, 3), lwd = 2, bty = "n")
}

graphics.off()
plot_cb()


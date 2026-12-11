functions {
  real icar_normal_lpdf(vector s, int J, array[] int node1, array[] int node2) {
    return -0.5 * dot_self(s[node1] - s[node2]);
  }
}
data {
  int<lower=1> N; int<lower=1> K; matrix[N, K] X; array[N] int<lower=0> y;
  int<lower=1> J; array[N] int<lower=1, upper=J> unidad;
  int<lower=1> N_edges;
  array[N_edges] int<lower=1, upper=J> node1;
  array[N_edges] int<lower=1, upper=J> node2;
  real<lower=0> scaling_factor;
  real icar_const;                 // constante de normalización del ICAR (se calcula en R)
}
parameters {
  real alpha; vector[K] beta; real<lower=0> inv_sqrt_phi;
  real<lower=0> sigma; real logit_rho;
  vector[J - 1] s_raw; vector[J] theta;
}
transformed parameters {
  real<lower=0> phi = 1 / square(inv_sqrt_phi);
  real<lower=0, upper=1> rho = inv_logit(logit_rho);
  vector[J] s = append_row(s_raw, -sum(s_raw));
  vector[J] re = sqrt(rho / scaling_factor) * s + sqrt(1 - rho) * theta;
}
model {
  vector[N] eta = alpha + X * beta + sigma * re[unidad];
  target += normal_lpdf(alpha | 2, 2.5);
  target += normal_lpdf(beta | 0, 2);
  target += normal_lpdf(inv_sqrt_phi | 0, 1) + log(2);
  target += normal_lpdf(sigma | 0, 1) + log(2);
  target += normal_lpdf(logit_rho | 0, 1);
  target += normal_lpdf(theta | 0, 1);
  target += icar_normal_lpdf(s | J, node1, node2) + icar_const;
  target += neg_binomial_2_log_lpmf(y | eta, phi);
}

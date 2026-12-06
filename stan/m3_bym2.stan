// M3: Binomial Negativa con estrato, zona y año + efecto BYM2 por unidad
functions {
  real icar_normal_lpdf(vector s, int J, array[] int node1, array[] int node2) {
    return -0.5 * dot_self(s[node1] - s[node2]);      // sin la línea de sum(s)
  }
}
data {
  int<lower=1> N;
  int<lower=1> K;
  matrix[N, K] X;
  array[N] int<lower=0> y;
  int<lower=1> J;
  array[N] int<lower=1, upper=J> unidad;
  int<lower=1> N_edges;
  array[N_edges] int<lower=1, upper=J> node1;
  array[N_edges] int<lower=1, upper=J> node2;
  real<lower=0> scaling_factor;
}
parameters {
  real alpha;
  vector[K] beta;
  real<lower=0> inv_sqrt_phi;
  real<lower=0> sigma;          // DE total del efecto de unidad
  real logit_rho;               // proporción espacial, en escala logit
  vector[J - 1] s_raw;          // componente espacial (ICAR); no se llama phi; el J-ésimo se calcula para que sume 0
  vector[J] theta;              // componente no espacial (iid)
}
transformed parameters {
  real<lower=0> phi = 1 / square(inv_sqrt_phi);
  real<lower=0, upper=1> rho = inv_logit(logit_rho);
  vector[J] s = append_row(s_raw, -sum(s_raw));       // suma exactamente 0
  vector[J] re = sqrt(rho / scaling_factor) * s + sqrt(1 - rho) * theta;   // varianza ≈ 1
}
model {
  vector[N] eta = alpha + X * beta + sigma * re[unidad];

  alpha ~ normal(2, 2.5);
  beta ~ normal(0, 2);
  inv_sqrt_phi ~ normal(0, 1);
  sigma ~ normal(0, 1);          // Morris et al. (2019)
  logit_rho ~ normal(0, 1);      // Morris et al. (2019)
  theta ~ normal(0, 1);          // estandarizado por definición (Riebler et al., 2016)
  target += icar_normal_lpdf(s | J, node1, node2);

  y ~ neg_binomial_2_log(eta, phi);
}
generated quantities {
  vector[N] log_lik;
  {
    vector[N] eta = alpha + X * beta + sigma * re[unidad];
    for (n in 1:N) log_lik[n] = neg_binomial_2_log_lpmf(y[n] | eta[n], phi);
  }
}
data {
  int<lower=1> N; int<lower=1> K; matrix[N, K] X; array[N] int<lower=0> y;
  int<lower=1> J; array[N] int<lower=1, upper=J> unidad;
}
parameters {
  real alpha; vector[K] beta; real<lower=0> inv_sqrt_phi;
  vector[J] u; real<lower=0> sigma;
}
transformed parameters {
  real<lower=0> phi = 1 / square(inv_sqrt_phi);
}
model {
  vector[N] eta = alpha + X * beta + u[unidad];
  target += normal_lpdf(alpha | 2, 2.5);
  target += normal_lpdf(beta | 0, 2);
  target += normal_lpdf(inv_sqrt_phi | 0, 1) + log(2);
  target += normal_lpdf(u | 0, sigma);
  target += normal_lpdf(sigma | 0, 1) + log(2);
  target += neg_binomial_2_log_lpmf(y | eta, phi);
}

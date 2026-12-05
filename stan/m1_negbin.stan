// M1: Binomial Negativa con estrato, zona y año (sin efectos aleatorios)

data {
  // núm de observaciones
  int<lower=1> N;
  // núm de predictoras
  int<lower=1> K;
  // matriz de predictoras, N filas por K columnas
  matrix[N, K] X;
  // variable respuesta: robos por unidad territorial por año
  array[N] int<lower=0> y;
}

parameters {
  // Y_n ~ Negbin(mu_n, phi)
  // log(mu_n) = alpha + X_n*beta
  
  // intercepto: alpha
  real alpha;
  // efecto por cada columna de X
  vector[K] beta;
  // 1 / sqrt(phi): coeficiente de variación extra respecto a Poisson
  real<lower=0> inv_sqrt_phi;
}

transformed parameters {
  // dispersión de la Binomial Negativa: Var = mu + mu^2 / phi
  real<lower=0> phi = 1 / square(inv_sqrt_phi);
}

model {
  // predictor lineal de cada observación
  vector[N] eta = alpha + X * beta;
  
  //----Prioris----
  alpha ~ normal(2, 2.5);        // robos/año de la referencia: entre ~0,1 y ~1000 (95 %)
  beta ~ normal(0, 2);           // efectos multiplicativos entre 1/55 y 55 (95 %)
  inv_sqrt_phi ~ normal(0, 1);   // media normal por la restricción lower=0
  
  //----Verosimilitud----
  y ~ neg_binomial_2_log(eta, phi); // Parametrización alternativa de la NegBin, recibe media y dispersión //Media=mu, Var=mu + mu^2/phi
}

generated quantities {
  vector[N] log_lik;                    // 1. se declara: aquí se guardará un valor por observación
  {
    vector[N] eta = alpha + X * beta;   // 2. se recalcula el predictor lineal (local, no se guarda)
    for (n in 1:N) {                    // 3. se recorren las observaciones
      log_lik[n] = neg_binomial_2_log_lpmf(y[n] | eta[n], phi);   // 4. se calcula y se guarda
    }
  }
}


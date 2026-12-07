// M2: Binomial Negativa con estrato, zona y año + efecto aleatorio por unidad (jerárquico)

data {
  // núm de observaciones
  int<lower=1> N;
  // núm de predictoras
  int<lower=1> K;
  // matriz de predictoras, N filas por K columnas
  matrix[N, K] X;
  // variable respuesta: robos por unidad territorial por año
  array[N] int<lower=0> y;
  // núm de unidades territoriales
  int<lower=1> J;
  // unidad a la que pertenece cada observación (de 1 a J)
  array[N] int<lower=1, upper= J> unidad;
}

parameters {
  // Y_n ~ Negbin(mu_n, phi)
  // log(mu_n) = alpha + X_n*beta + u[unidad];
  
  // intercepto: alpha
  real alpha;
  // efecto por cada columna de X
  vector[K] beta;
  // 1 / sqrt(phi): coeficiente de variación extra respecto a Poisson
  real<lower=0> inv_sqrt_phi;
  // efecto (ajuste) propio de cada unidad
  vector[J] u;
  // desviación estándar de los efectos de unidad
  real<lower=0> sigma;
}

transformed parameters {
  // dispersión de la Binomial Negativa: Var = mu + mu^2 / phi
  real<lower=0> phi = 1 / square(inv_sqrt_phi);
}

model {
  // predictor lineal: estrato, zona, año y efecto de la unidad
  vector[N] eta = alpha + X * beta + u[unidad];

  //---- Priors ----
  alpha ~ normal(2, 2.5);
  beta ~ normal(0, 2);
  inv_sqrt_phi ~ normal(0, 1);
  u ~ normal(0, sigma);          // efectos de unidad: distribución común (jerárquico)
  sigma ~ normal(0, 1);          // hiperprior: media normal por lower=0

  //---- Verosimilitud ----
  y ~ neg_binomial_2_log(eta, phi);
}

generated quantities {
  vector[N] log_lik;                    // 1. se declara: aquí se guardará un valor por observación
  {
    vector[N] eta = alpha + X * beta + u[unidad];   // 2. se recalcula el predictor lineal (local, no se guarda)
    for (n in 1:N) {                    // 3. se recorren las observaciones
      log_lik[n] = neg_binomial_2_log_lpmf(y[n] | eta[n], phi);   // 4. se calcula y se guarda
    }
  }
}


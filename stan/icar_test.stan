// Prueba del ICAR: solo el prior, sin datos.
// Sirve para verificar el grafo (node1, node2): los vecinos deben salir correlacionados.
functions {
  // log-densidad del ICAR: penaliza las diferencias entre vecinos
  real icar_normal_lpdf(vector s, int J, array[] int node1, array[] int node2) {
    return -0.5 * dot_self(s[node1] - s[node2]);
  }
}
data {
  int<lower=1> J;                               // núm. de unidades
  int<lower=1> N_edges;                         // núm. de pares de vecinos
  array[N_edges] int<lower=1, upper=J> node1;   // primer extremo de cada par
  array[N_edges] int<lower=1, upper=J> node2;   // segundo extremo (node1 < node2)
}
parameters {
  vector[J - 1] s_raw;                          // J-1 valores libres
}
transformed parameters {
  vector[J] s = append_row(s_raw, -sum(s_raw)); // el último hace que la suma sea exactamente 0
}
model {
  target += icar_normal_lpdf(s | J, node1, node2);
}

functions {
  real icar_normal_lpdf(vector s, int J, array[] int node1, array[] int node2) {
    return -0.5 * dot_self(s[node1] - s[node2])
           + normal_lpdf(sum(s) | 0, 0.001 * J);
  }
}
data {
  int<lower=1> J;
  int<lower=1> N_edges;
  array[N_edges] int<lower=1, upper=J> node1;
  array[N_edges] int<lower=1, upper=J> node2;
}
parameters {
  vector[J] s;
}
model {
  s ~ icar_normal(J, node1, node2);
}

# 11_figuras.R — figuras del artículo (fondo blanco) y de la exposición (fondo oscuro)
# Se corre completo con Source, después de 06–10. No vuelve a ajustar ningún modelo: lee los .rds.
library(here); library(dplyr); library(ggplot2); library(sf); library(rstan); library(bayesplot)

dir_art  <- here("resultados", "figuras")
dir_expo <- here("exposicion", "figuras")
dir.create(dir_art,  recursive = TRUE, showWarnings = FALSE)
dir.create(dir_expo, recursive = TRUE, showWarnings = FALSE)

# ---- Colores y temas ----
source(here("R", "paleta.R"))                 # naranja, azul, gris
carbon <- "#1E1E1E"; texto <- "#EDEDED"       # solo para el tema oscuro de la exposición

tema_claro  <- theme_minimal(base_size = 12)
tema_oscuro <- theme_minimal(base_size = 14) +
  theme(plot.background   = element_rect(fill = carbon, colour = NA),
        panel.background  = element_rect(fill = carbon, colour = NA),
        legend.background = element_rect(fill = carbon, colour = NA),
        text = element_text(colour = texto), axis.text = element_text(colour = texto),
        strip.text = element_text(colour = texto),
        panel.grid = element_line(colour = "#3A3A3A"))

# guarda la misma figura en las dos versiones
guardar <- function(g, nombre, w = 8, h = 4.5, extra = theme()) {
  ggsave(file.path(dir_art,  paste0(nombre, ".png")), g + tema_claro  + extra,
         width = w, height = h, dpi = 300, bg = "white")
  ggsave(file.path(dir_expo, paste0(nombre, ".png")), g + tema_oscuro + extra,
         width = w, height = h, dpi = 300, bg = carbon)
}

d <- readRDS(here("resultados", "datos_modelos.rds"))
X <- d$stan$X

# =========================================================
# 1. Área de las unidades (artículo, sección 2.5)
# =========================================================
unidades <- d$tabla |>
  group_by(unidad, zona, estrato_modelo) |>
  summarise(robos = mean(n), area = exp(first(log_area)), .groups = "drop")

# cifras del artículo: área mínima, máxima y cuántas veces más grandes son las veredas
round(c(area_min_km2 = min(unidades$area),
        area_max_km2 = max(unidades$area),
        veces_vereda_vs_comuna = median(unidades$area[unidades$zona == "Vereda"]) /
          median(unidades$area[unidades$zona == "Comuna"])), 2)

g_area <- ggplot(unidades, aes(area, robos, colour = zona)) +
  geom_point(alpha = 0.7, size = 1.8) +
  geom_smooth(method = "lm", se = FALSE, linewidth = 0.8) +
  scale_x_log10() +
  scale_y_continuous(trans = "log1p", breaks = c(0, 1, 5, 20, 100)) +
  scale_colour_manual(values = c("Comuna" = naranja, "Cabecera o expansión" = azul, "Vereda" = gris)) +
  labs(x = "Área (km², escala log)", y = "Robos anuales medios", colour = NULL)
guardar(g_area, "robos_vs_area", extra = theme(legend.position = "bottom"))

g_area_estrato <- ggplot(unidades, aes(estrato_modelo, area)) +
  geom_boxplot(fill = naranja, colour = "grey60", outlier.alpha = 0.5) +
  scale_y_log10() +
  labs(x = "Estrato moda", y = "Área (km², escala log)")
guardar(g_area_estrato, "area_por_estrato")

# =========================================================
# 2. Razón de robos frente al estrato 1, tres modelos
# =========================================================
estr <- paste0("estrato_modelo", 2:6)
razones <- bind_rows(lapply(c(M1 = "m1.rds", M2 = "m2.rds", M3 = "m3.rds"), \(f) {
  fit <- readRDS(here("resultados", f))
  b   <- rstan::extract(fit, pars = "beta")$beta
  rm(fit); invisible(gc())
  colnames(b) <- colnames(X)
  R <- exp(b[, estr])
  tibble(estrato = paste("Estrato", 2:6),
         mediana = apply(R, 2, median),
         inf     = apply(R, 2, quantile, 0.025),
         sup     = apply(R, 2, quantile, 0.975))
}), .id = "modelo")

g_raz <- ggplot(razones, aes(estrato, mediana, colour = modelo)) +
  geom_hline(yintercept = 1, linetype = "dashed", colour = gris) +
  geom_pointrange(aes(ymin = inf, ymax = sup), position = position_dodge(width = 0.5)) +
  scale_y_log10() +
  coord_flip() +
  scale_colour_manual(values = c(M1 = gris, M2 = azul, M3 = naranja)) +
  labs(x = NULL, y = "Razón de robos frente al estrato 1 (escala log)", colour = "Modelo")
guardar(g_raz, "razones_estrato", w = 7, h = 4.5)

# =========================================================
# 3. M3: convergencia y mapa de probabilidades
# =========================================================
m3  <- readRDS(here("resultados", "m3.rds"))
arr <- as.array(m3, pars = c("alpha", "beta[2]", "beta[5]", "phi", "sigma", "rho"))
dimnames(arr)[[3]] <- c("alpha", "Estrato 3", "Estrato 6", "phi", "sigma", "rho")
post3 <- rstan::extract(m3, pars = c("beta", "sigma", "rho", "re", "inv_sqrt_phi"))
rm(m3); invisible(gc())
colnames(post3$beta) <- colnames(X)

color_scheme_set(c("#FAD7B5", "#F5B97F", "#F0A868", naranja, "#B35F14", "#7A3D08"))
g_tr <- mcmc_trace(arr, facet_args = list(ncol = 3)) +
  scale_colour_manual(values = c(naranja, azul, gris, "#7A3D08")) +
  labs(colour = "Cadena")
guardar(g_tr, "trazas_m3", w = 10, h = 5.5, extra = theme(legend.position = "bottom"))

g_acf <- mcmc_acf(arr, lags = 20)
guardar(g_acf, "acf_m3", w = 10, h = 7)

p_exc <- colMeans(post3$re * as.vector(post3$sigma) > 0)
mapa  <- d$capa_m |> select(codigo) |> mutate(p = p_exc)
g_map <- ggplot(mapa) +
  geom_sf(aes(fill = p), colour = "grey50", linewidth = 0.1) +
  scale_fill_gradient2(low = "#2166AC", mid = "white", high = "#B2182B",
                       midpoint = 0.5, limits = c(0, 1),
                       name = "P(más robos\nde lo esperado)")
guardar(g_map, "mapa_prob_exceso", w = 7, h = 6,
        extra = theme(axis.text = element_blank(), axis.title = element_blank(),
                      panel.grid = element_blank()))

# =========================================================
# 4. Densidades posteriores: Stan frente a INLA
# =========================================================
if (requireNamespace("INLA", quietly = TRUE)) {
  m3_inla <- readRDS(here("resultados", "m3_inla.rds"))
  mf <- m3_inla$marginals.fixed
  mh <- m3_inla$marginals.hyperpar
  hp <- function(patron) mh[[grep(patron, names(mh))]]
  
  pars <- list(
    "Estrato 3 (β)" = list(stan = post3$beta[, "estrato_modelo3"], inla = mf[["estrato_modelo3"]]),
    "Estrato 6 (β)" = list(stan = post3$beta[, "estrato_modelo6"], inla = mf[["estrato_modelo6"]]),
    "Log área (β)"  = list(stan = post3$beta[, "log_area_c"],      inla = mf[["log_area_c"]]),
    "σ"             = list(stan = as.vector(post3$sigma),
                           inla = INLA::inla.tmarginal(\(x) 1 / sqrt(x), hp("Precision for unidad"))),
    "ρ"             = list(stan = as.vector(post3$rho), inla = hp("Phi for unidad")),
    "φ"             = list(stan = 1 / as.vector(post3$inv_sqrt_phi)^2, inla = hp("size"))
  )
  dens_df <- bind_rows(lapply(names(pars), \(n) {
    s <- density(pars[[n]]$stan)
    i <- as.data.frame(INLA::inla.smarginal(pars[[n]]$inla))
    bind_rows(data.frame(parametro = n, metodo = "Stan (MCMC)", x = s$x, y = s$y),
              data.frame(parametro = n, metodo = "INLA",        x = i$x, y = i$y))
  }))
  dens_df$parametro <- factor(dens_df$parametro, levels = names(pars))
  
  g_dens <- ggplot(dens_df, aes(x, y, colour = metodo, linetype = metodo)) +
    geom_line(linewidth = 0.8) +
    facet_wrap(~ parametro, scales = "free", ncol = 3) +
    scale_colour_manual(values = c("Stan (MCMC)" = azul, "INLA" = naranja)) +
    labs(x = NULL, y = "Densidad posterior", colour = NULL, linetype = NULL)
  guardar(g_dens, "densidades_stan_inla", w = 10, h = 5.5, extra = theme(legend.position = "bottom"))
} else {
  message("INLA no está instalado: no se generó densidades_stan_inla.png")
}
# CHALLENGE 0 ####

# Load libraries:
library(rgbif)          # to get GBIF data
library(tidyverse)      # to do data science
library(plotly)         # to create interactive web-based graphs
library(sf)             # to work with geospatial vector data
library(leaflet)        # to create dynamic maps
library(viridis)        # to use the inferno color palette
library(DT)             # to display data frames as interactive HTML tables

crayfishes <- data.frame(
  species = c(
    "Faxonius limosus",
    "Faxonius virilis",
    "Pontastacus leptodactylus",
    "Pacifastacus leniusculus",
    "Procambarus clarkii",
    "Procambarus virginalis",
    "Procambarus acutus"),
  taxonKey = c(
    "7TVRJ",
    "7TVTY",
    "7WKSK",
    "7W7FR",
    "7WLRT",
    "7WLYV",
    "7WLQN"
  )
)

# Get occurrences from GBIF
cray_gbif <- rgbif::occ_search(
  taxonKey = paste(crayfishes$taxonKey, collapse = ";"),
  country = "BE",
  gadmGid = "BEL.2_1", # Flanders
  year = lubridate::year(Sys.Date())
)
# Get timestamp of the query
query_datetime <- Sys.time()
# Get the data
cray_df <- cray_gbif$data



# CHALLENGE 1 ####

## Chart 1 - left - Plot per date (year/month) and species ####
n_obs_per_month_species <-
  cray_df |>
  dplyr::count(year, month, species) |>
  # Combine year and month to a single date
  dplyr::mutate(date = sprintf("%s-%02d", year, month)) |>
  dplyr::arrange(date, species) |>
  dplyr::relocate(date, species, n, dplyr::everything())
p <- ggplot2::ggplot(n_obs_per_month_species) +
  geom_col(aes(x = date, y = n, fill = species)) +
  # Use inferno colors for the species
  scale_fill_viridis_d(option = "inferno")
plotly::ggplotly(p)

## Chart 2 - right - leaflet map ####

# Create a spatial data.frame with sf
cray_sf <- sf::st_as_sf(
  cray_df,
  coords = c("decimalLongitude", "decimalLatitude"),
  crs = 4326
)

# Create a palette that maps species to colors
lev <- levels(factor(cray_sf$species))
pal <- leaflet::colorFactor(
  palette = viridis::inferno(length(lev)),
  domain = lev
)

# Create leaflet map with the 100 most recent observations of crayfishes
cray_sf |>
  dplyr::arrange(desc(eventDate)) |>
  dplyr::slice_head(n = 100) |>
  leaflet() |>
  leaflet::addTiles() |>
  leaflet::setView(lng = 4.26,lat = 51.00, zoom = 6) |>
  leaflet::addCircleMarkers(
    popup = ~paste0(cray_sf$eventDate, ": ", cray_sf$species),
    color = pal(cray_sf$species),
    stroke = FALSE,
    fillOpacity = 0.5,
    radius = 4
  ) |>
  leaflet::addLegend(pal = pal, values = ~species, position = "bottomright")


# CHALLENGE 2 ####

## First valuebox: date and species of the last observation ####
last_obs <- cray_df |>
  dplyr::arrange(desc(eventDate)) |>
  dplyr::slice_head(n = 1)
date_last_obs <- last_obs$eventDate

## Second valuebox: number of observations in the last month ####
limit_datetime <- Sys.Date() - lubridate::dmonths(1)
n_obs_last_month <- cray_df |>
  dplyr::filter(eventDate >= limit_datetime) |>
  nrow()
n_obs_last_month

## Tabset: The 10 most recent observations ####
recent_obs <- cray_df |>
  dplyr::arrange(desc(eventDate)) |>
  dplyr::slice_head(n = 10) |>
  dplyr::select(eventDate, species, stateProvince, municipality)
DT::datatable(recent_obs)


# CHALLENGE 3 ####

# Table with all observations
details_df <- cray_df |>
  dplyr::select(
    key,
    eventDate,
    species,
    individualCount,
    decimalLatitude,
    decimalLongitude,
    stateProvince,
    municipality,
    recordedBy,
    license
  )
DT::datatable(details_df)

# Text to insert under the table as Markdown

# Data retrieved from the Global Biodiversity Information Facility
# [GBIF](https://www.gbif.org) at `r lubridate::as_datetime(query_datetime)`.
# For more info about a specific observation, add the `key` value to the
# prefix `https://www.gbif.org/occurrence/`, e.g.
# [`https://www.gbif.org/occurrence/6063643450`](https://www.gbif.org/occurrence/6063643450).

# Link to the dashboard logo
# https://github.com/inbo/craywatch/blob/da00924afe82be9eec3aac95b331a664f90db314/assets/images/logo.png?raw=true

# Link to INBO homepage (EN)
# https://www.vlaanderen.be/inbo/home/

# Link to INBO Linkedin page
# https://www.linkedin.com/company/inbo-research-institute-for-nature-and-forest/posts/

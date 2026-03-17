# simpler_grants_gov_api
R code to work with the simpler.grants.gov API.

## Overview
This repo contains functions to work with the API from https://simpler.grants.gov/. Documentation for the API is available from the [Simpler.Grants.gov Wiki](https://wiki.simpler.grants.gov/product/api), but since the API is changing regularly, this documentation is currently (as of 2026-03-17) out of date.

The general workflow is that you first create a query with the `create_query()` function and then pass the results of that query to the `search_opps()` function to run the query and return the search results. If you want to get the full opportunity information for these NOFOs (including full text download links), pass the resulting `opportunity_id` values into the `fetch_opps()` function. The repo also contains a convenience function, `get_options()`, to display valid inputs to the `create_query()` function.

## Setting up
The API requires an API key to authenticate, so go to https://simpler.grants.gov/developer and click on "Manage API Keys". It'll prompt you to log in to the site using your login.gov credentials, and then follow the prompts to create your key. 

Once you have a key, save it as an environment variable named `SIMPLER_GRANTS_API_KEY`. The easiest way to do this is to add a line to your .Renviron file that looks like this:
```
SIMPLER_GRANTS_API_KEY = "your_key_goes_here"
```
And then restart R. The `search_opps()` and `fetch_opps()` functions will then auto-load this key from your current R environment using the base R `Sys.getenv()` function.

## Using the functions
To search for and retrieve opportunities from the API, first load the .r file with `source()`
```r
source("simpler_grants_gov_api.r")
```

You can then look for available search options and valid inputs to those options using the `get_options()` function. To get all options, run 
```r
the_options <- get_options()
```
and it will return a list of valid input options for each argument to the `search_opps()` function. Or you can print out the options for a specific argument by using the optional `the_arg` argument.
```r
get_options("top_level_agency")
```

Next, create the query you want to run using the `create_query()` argument. Search options and filters are implemented as arguments to this function. To search for forecasted NOFOs from the NIH sorted in descending order by posting date, do 
```r
mq <- create_query(top_level_agency = "HHS-NIH11", opportunity_status = "forecasted", sort_by = "post_date", my_sort_order = "descending")
```
Or to search for NOFOs with NICHD participation that are currently accepting applications, do 
```r
mq <- create_query(assistance_listing_number = "93.865", opportunity_status = "posted", sort_by = "post_date", my_sort_order = "descending")
```
And so on.

To then execute the search and retrieve the matching results, simply run
```r
the_opps <- search_opps(mq)
```
The function will then retrieve the first batch of results and, if necessary, make additional calls to the API to retrieve all matching search results. To only retrieve a selected number of results, use the optional `max_results` argument to retrieve that number.
```r
the_opps <- search_opps(mq, max_results = 50)
```
The resulting data frame has most of the information most people are looking for, but if you want additional information, or if you want to know where to get the full texts of the announcement, the competition forms, and competition instructions, pass the resulting opportunity IDs into the `fetch_opps()` function
```r
full_opp_data <- fetch_opps(the_opps$opportunity_id)
```
This will return a lot of data, so be careful. The function will request the information at a rate of up to one NOFO per second and return a list of the requested NOFOs. The resulting object for each NOFO is a very deeply nested list that I have not yet attempted to wrangle in any meaningful way. You should be able to get to most of it using the `$` syntax, though, so this might be good enough.

## Note
I have not yet fully tested all of the arguments to the `create_query()` function to see if they will actually retrieve valid results, so caveat emptor. I plan to do this testing over the coming days and weeks and I will post updates to the .r file as I find bugs. But if you find any before I get to them, please let me know so I can fix the crazy JSON request format accordingly.

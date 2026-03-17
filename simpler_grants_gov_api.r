# API documentation at https://wiki.simpler.grants.gov/product/api

## do a get_options() function to look up available values 
## format as a named list of character vectors
## allow user to specify an argument, so get_options("opportunity_status") to return the vector of options
get_options <- function(the_arg = NA) {
	the_options <- list(
	top_level_agency = c("DOC", "DOD", "DOE", "DOI", "DOL", "DOS", "EPA", "NASA", "HHS", "HHS-AHRQ", "HHS-HRSA", "HHS-IHS", "HHS-FDA", "HHS-NIH11", "HHS-SAMHS-SAMHSA", "NSF", "VA", "USAID", "USDOJ", "others not listed"),
	funding_instrument = c("cooperative_agreement", "grant", "other", "others not listed"),
	funding_category = c("affordable_care_act", "agriculture", "arts", "business_and_commerce", "community_development", "consumer_protection", "disaster_prevention_and_relief", "education", "employment_labor_and_training", "energy", "energy_infrastructure_and_critical_mineral_and_materials", "environment", "food_and_nutrition", "health", "housing", "humanities", "information_and_statistics", "infrastructure_investment_and_jobs_act", "income_security_and_social_services", "law_justice_and_legal_services", "natural_resources", "opportunity_zone_benefits", "regional_development", "recovery_act", "science_technology_and_other_research_and_development", "transportation", "other"),
	applicant_type = c("city_or_township_governments", "county_governments", "federally_recognized_native_american_tribal_governments", "for_profit_organizations_other_than_small_businesses", "independent_school_districts", "nonprofits_non_higher_education_with_501c3", "nonprofits_non_higher_education_without_501c3", "other", "other_native_american_tribal_organizations", "private_institutions_of_higher_education", "public_and_indian_housing_authorities", "public_and_state_institutions_of_higher_education", "small_businesses", "special_district_governments", "state_governments"),
	opportunity_status = c("archived", "closed", "forecasted", "posted"),
	sort_by = sort(c("relevancy", "opportunity_id", "opportunity_number", "opportunity_title", "post_date", "close_date", "agency_code", "agency_name", "top_level_agency_name", "award_floor", "award_ceiling")),
	sort_order = c("ascending", "descending")
	)
	if (is.na(the_arg) == TRUE) {
	   return(the_options)
	}
	else {
	   return(the_options[the_arg])
	}
}

create_query <- function(my_query = "", query_operator = "", top_level_agency = "", funding_instrument = "", funding_category = "", applicant_type = "", opportunity_status = "", post_date_start = "", post_date_end = "", close_date_start = "", close_date_end = "", award_floor = "", award_ceiling = "", expected_awards_min = "", expected_awards_max = "", expected_funding_min = "", expected_funding_max = "", assistance_listing_number = "", is_cost_sharing = "", per_page = 25, start_page = 1, sort_by = "post_date", my_sort_order = "descending") {
	the_q <- list(
		query = jsonlite::unbox(my_query),
		query_operator = jsonlite::unbox(query_operator),
		filters = list(
		   agency = list("one_of" = top_level_agency),
		   funding_instrument = list("one_of" = funding_instrument),
		   funding_category = list("one_of" = funding_category),
		   applicant_type = list("one_of" = applicant_type),
		   opportunity_status = list("one_of" = opportunity_status),
		   post_date = list(
		      start_date = jsonlite::unbox(post_date_start),
		      end_date = jsonlite::unbox(post_date_end)
		   ), 
		   close_date = list(
		     start_date = jsonlite::unbox(close_date_start),
		     end_date = jsonlite::unbox(close_date_end)
		   ), 
		   award_floor = list("min" = jsonlite::unbox(award_floor)), 
		   award_ceiling = list("max" = jsonlite::unbox(award_ceiling)), 
		   expected_number_of_awards = list(
		      "min" = jsonlite::unbox(expected_awards_min),
		      "max" = jsonlite::unbox(expected_awards_max)
		   ), 
		   estimated_total_program_funding = list(
		      "min" = jsonlite::unbox(expected_funding_min),
		      "max" = jsonlite::unbox(expected_funding_max)
		   ), 
		   assistance_listing_number = list("one_of" = assistance_listing_number), 
		   is_cost_sharing = list("one_of" = is_cost_sharing)
		),
		pagination = list(
		  page_offset = jsonlite::unbox(start_page),
		  page_size = jsonlite::unbox(per_page),
		  sort_order = list(list(
		    order_by = jsonlite::unbox(sort_by),
			sort_direction = jsonlite::unbox(my_sort_order)
		  ))
		)
	)
	the_q <- the_q[the_q != ""]
	the_q$filters <- the_q$filters[sapply(1:length(the_q$filters), function(x) any(the_q$filters[[x]] != ""))]
	the_q <- jsonlite::toJSON(the_q)
	return(the_q)
} 


## swagger page at https://api.simpler.grants.gov/docs#/Opportunity%20v1/post_v1_opportunities_search
## maybe add logic for HTTP errors
search_opps <- function(mq, start_number = 1, max_results = Inf) {
	my_key = Sys.getenv("SIMPLER_GRANTS_API_KEY") ## make sure the API key is there
	theData <- list()
	the_response <- httr::POST("https://api.simpler.grants.gov/v1/opportunities/search", httr::add_headers("X-API-Key" = my_key, "Content-Type" = "application/json"), httr::accept_json(), body = mq)
	the_response <- httr::content(the_response, as = "text", encoding = "UTF-8")
	theData[[1]] <- jsonlite::fromJSON(the_response, flatten = TRUE)
	total_pages <- theData[[1]]$pagination_info$total_pages
	total_results <- theData[[1]]$pagination_info$total_records
	if (total_results == 0) {
		message("No results found")
		return(NA)
	}
	results_retrieved <- theData[[1]]$pagination_info$page_size
	data_pages <- list()
	data_pages[[1]] <- theData[[1]]$data
	## there's a ton of info in the facet data; maybe have a function just for the facets
	current_page <- 1
	max_pages_needed <- ceiling(max_results / results_retrieved)
	if (max_pages_needed < total_pages) {
		total_pages <- max_pages_needed
	}
	message(paste("Found", total_results, "results.  Retrieving", total_pages, "total batches"))
	if (total_pages > 1) {
		for (i in 2:total_pages) {
			Sys.sleep(1)
			last_page <- current_page
			current_page <- current_page + 1
			mq <- gsub(paste0("page_offset\":", last_page), paste0("page_offset\":", current_page), mq)
			the_response <- httr::POST("https://api.simpler.grants.gov/v1/opportunities/search", httr::add_headers("X-API-Key" = my_key, "Content-Type" = "application/json"), httr::accept_json(), body = mq)
			the_response <- httr::content(the_response, as = "text", encoding = "UTF-8")
			theData[[i]] <- jsonlite::fromJSON(the_response, flatten = TRUE)
			data_pages[[i]] <- theData[[i]]$data
			message(paste("Retrieved page", current_page, "of", total_pages))
		}
	}
	data_pages <- do.call(plyr::rbind.fill, data_pages)
	data_pages$opportunity_assistance_numbers <- sapply(1:nrow(data_pages), function(x) paste(data_pages$opportunity_assistance_listings[[x]]$assistance_listing_number, collapse = ";"))
	data_pages$opportunity_assistance_titles <- sapply(1:nrow(data_pages), function(x) paste(data_pages$opportunity_assistance_listings[[x]]$program_title, collapse = ";"))
	data_pages$opportunity_assistance_listings <- NULL
	data_pages$summary.applicant_types <- sapply(data_pages$summary.applicant_types, paste, collapse = ";")
	data_pages$summary.funding_categories <- sapply(data_pages$summary.funding_categories, paste, collapse = ";")
	data_pages$summary.funding_instruments <- sapply(data_pages$summary.funding_instruments, paste, collapse = ";")
	data_pages$summary.summary_description <- gsub("<.+?>", "", data_pages$summary.summary_description)
	data_pages$summary.summary_description <- gsub("&nbsp;", " ", data_pages$summary.summary_description)
	data_pages$summary.summary_description <- gsub("\\s", " ", data_pages$summary.summary_description)
	message("Done")
	return(data_pages)
}

## maybe add logic for HTTP errors
fetch_opps <- function(opportunity_ids) {
	my_key = Sys.getenv("SIMPLER_GRANTS_API_KEY") ## make sure the API key is there
	theData <- list()
	the_urls <- paste0("https://api.simpler.grants.gov/v1/opportunities/", opportunity_ids)
	for (i in 1:length(opportunity_ids)) {
		the_page <- httr::GET(the_urls[[i]], httr::add_headers("X-API-Key" = my_key, "Content-Type" = "application/json"))
		theData[[i]] <- httr::content(the_page, as = "text", encoding = "UTF-8")
		theData[[i]] <- jsonlite::fromJSON(theData[[i]])
		theData[[i]] <- theData[[i]]$data
		Sys.sleep(1)
	}
	return(theData)
}
## the response to this is a crazy nested list, so I have not yet tried to parse it in any meaningful way
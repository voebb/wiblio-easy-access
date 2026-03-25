# frozen_string_literal: true

ZlbEasyAccess::Engine.routes.draw do
  get "/examples" => "examples#index"
  # define routes here
end

Discourse::Application.routes.draw { mount ::ZlbEasyAccess::Engine, at: "zlb-easy-access" }

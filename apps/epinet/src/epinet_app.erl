%%%-------------------------------------------------------------------
%% @doc epinet public API
%% @end
%%%-------------------------------------------------------------------

-module(epinet_app).

-behaviour(application).

-export([start/2, stop/1]).

start(_StartType, _StartArgs) ->
    epinet_sup:start_link().

stop(_State) ->
    ok.

%% internal functions

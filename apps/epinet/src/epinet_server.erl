%%%-------------------------------------------------------------------
%% @doc epinet public API
%% @end
%%%-------------------------------------------------------------------

-module(epinet_server).

-behaviour(gen_server).

%% API
-export([start_link/0]).
%% gen_server callbacks
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2, code_change/3]).
-export([handle_client/1]).

start_link() ->
  gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

init([]) ->
    AP_IP = {0,0,0,0},
    Port = 8080,

    Options = [
              binary,
              {packet, 0},
              {active, true},
              {reuseaddr, true},
              {ip, AP_IP}
              ],
    case gen_tcp:listen(Port, Options) of
        {ok, LSock} ->
            self() ! accept,
            {ok, #{listening_socket => LSock}};
        {error, Reason} ->
            {stop, Reason}
    end.

handle_call(_Request, _From, State) ->
    {reply, ok, State}.

handle_cast(_Msg, State) ->
    {noreply, State}.

handle_info(accept, State = #{listening_socket := LSock}) ->
    case gen_tcp:accept(LSock) of 
        {ok, Sock} ->
            spawn(?MODULE, handle_client, [Sock]),
            self() ! accept,
            {noreply, State};
        {error, _Reason} ->
            self() ! accept,
            {noreply, State}
    end;
handle_info(_Info, State) ->
    {noreply, State}.

terminate(_Reason, #{listening_socket := LSock}) ->
    gen_tcp:close(LSock),
    ok.

code_change(_OldVsn, State, _Extra) ->
    {ok, State}.

handle_client(Sock) ->
    gen_tcp:send(Sock, <<"-- Connection Stable. Data link listening... --\n">>),
    data_capture_loop(Sock). 

data_capture_loop(Sock) ->
    receive
        {tcp, Sock, Data} ->
            store_data(Data),
            data_capture_loop(Sock);
        {tcp_closed, Sock} ->
            ok;
        {tcp_error, Sock, _Reason} ->
            ok
    after 30000 ->
        gen_tcp:close(Sock)
    end.

store_data(Data) ->
    LogFile = "/var/log/epinet/captured_payloads.log", 
    case file:open(LogFile, [append, binary, delayed_write]) of
        {ok, FileHandle} ->
            {{Y, M, D}, {H, Min, S}} = erlang:localtime(),
            Timestamp = io_lib:format("[~4..0w-~2..0w-~2..0w ~2..0w:~2..0w:~2..0w] ", [Y,M,D,H,Min,S]),
            file:write(FileHandle, [Timestamp, Data, <<"\n">>]),
            file:close(FileHandle);
        {error, Reason} ->
            io:format("Log Write Failed (~p). Payload: ~p~n", [Reason, Data])
    end.

%% internal functions

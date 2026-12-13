defmodule Cake.Books.Adapters do
  @moduledoc """
  Behaviour for raw binary storage of book files.

  Adapters handle reading and writing source binaries (PDFs, etc.) to a
  storage backend. Structured data (ParsedBook records, Chunks) remains in
  Postgres via `Cake.Books.Persistence` — this behaviour is strictly for
  the raw file I/O.

  Currently reads entire files into memory. Streaming may be needed for
  very large documents in the future.

  ## Key scheme

  Keys follow the pattern `cake-documents/<tenant>/<gds>/<unique-id>`.
  For books, the unique ID is the upload's sanitized file name, an
  underscore, and the first 12 hex characters of the file's SHA-256 (built in
  `CakeWeb.UploadLive`), to aid human readability when browsing the storage
  backend directly.
  """
  @moduledoc trace: ["SPEC-0061", "SPEC-0064", "SPEC-0121"]

  @typedoc """
  A storage key as `build_key/3` produces it:
  `cake-documents/<tenant>/<gds>/<unique-id>`.
  """
  @type key :: String.t()

  @typedoc """
  Error reasons returned by adapter implementations.

  Disk returns `t:File.posix/0` atoms. S3 passes through opaque ExAws
  errors — `ExAws.request/1` specs `{:error, term()}`, so the S3
  contribution is `term()` until ExAws publishes a concrete error type.
  The union collapses to `term()` for dialyzer today, but enumerating
  `File.posix()` explicitly documents the Disk contract and will become
  enforceable once ExAws narrows its spec.
  """
  @type adapter_error :: File.posix() | term()

  @doc "Reads the binary stored under `key`."
  @callback read(key()) :: {:ok, binary()} | {:error, adapter_error()}

  @doc "Writes `binary` under `key`, overwriting any existing object."
  @callback write(key(), binary()) :: :ok | {:error, adapter_error()}

  @doc "Whether an object exists under `key`."
  @callback exists?(key()) :: boolean()

  @doc "Deletes the object stored under `key`."
  @callback delete(key()) :: :ok | {:error, adapter_error()}

  @doc """
  The configured storage adapter: `config :cake, :book_storage_adapter`,
  defaulting to `Cake.Books.Adapters.Disk`.
  """
  @doc trace: ["SPEC-1720"]
  @spec adapter() :: module()
  def adapter do
    Application.get_env(:cake, :book_storage_adapter, Cake.Books.Adapters.Disk)
  end

  @doc """
  The tenant segment of storage keys: `config :cake, :book_storage_tenant`,
  defaulting to `"default"`.
  """
  @doc trace: ["SPEC-0206"]
  @spec tenant() :: String.t()
  def tenant do
    Application.get_env(:cake, :book_storage_tenant, "default")
  end

  @doc """
  Builds a storage key, `cake-documents/<tenant>/<gds>/<unique-id>`, with
  `tenant` defaulting to `tenant/0`. The components are interpolated
  unchanged: a key is an identifier, so it is never sanitized, and this
  function does not validate it. `valid_key?/1` is there for callers and
  adapters to apply — `Cake.Books.Adapters.Disk` and `CakeWeb.BooksController`
  do, the S3 adapter does not, and `CakeWeb.UploadLive` writes the keys it
  generates without checking them.
  """
  @doc trace: ["SPEC-0176", "SPEC-1671"]
  @spec build_key(String.t(), String.t(), String.t()) :: key()
  def build_key(tenant \\ tenant(), gds, unique_id) do
    "cake-documents/#{tenant}/#{gds}/#{unique_id}"
  end

  @doc """
  Whether `key` may be handed to an adapter.

  Adapters resolve keys under a root (`Disk` joins them onto
  `:book_storage_root`), so a key must never be able to climb out of it: any
  `..` path segment is refused, as are empty, blank, NUL-bearing, and
  non-binary keys. A leading `/` is allowed — `Path.join/2` keeps it under
  the root, and legacy rows carry path-shaped keys. Request-facing code
  checks this before touching storage; `Disk` checks it again itself.
  """
  @doc trace: ["SPEC-0601", "SPEC-1671", "SPEC-1672"]
  @spec valid_key?(term()) :: boolean()
  def valid_key?(key) when is_binary(key) do
    String.trim(key) != "" and not String.contains?(key, <<0>>) and
      ".." not in Path.split(key)
  end

  def valid_key?(_key), do: false
end

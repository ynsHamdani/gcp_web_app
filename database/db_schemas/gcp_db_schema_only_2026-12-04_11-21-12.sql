--
-- PostgreSQL database dump
--

\restrict upYfFEIb021OFXwuu6Ka6dgZQ8O3XH4iHPfz4DaxnOqwOBvY7OPjKUq3USs23Ku

-- Dumped from database version 18.7 (3190d2f)
-- Dumped by pg_dump version 18.7

-- Started on 2026-12-04 11:21:12

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 2 (class 3079 OID 65536)
-- Name: postgis; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA public;


--
-- TOC entry 5107 (class 0 OID 0)
-- Dependencies: 2
-- Name: EXTENSION postgis; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION postgis IS 'PostGIS geometry and geography spatial types and functions';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 245 (class 1259 OID 24619)
-- Name: admin_audit_log; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.admin_audit_log (
    audit_id bigint NOT NULL,
    actor_user_id bigint,
    action character varying(100) NOT NULL,
    target_type character varying(80) NOT NULL,
    target_id character varying(160),
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.admin_audit_log OWNER TO neondb_owner;

--
-- TOC entry 244 (class 1259 OID 24618)
-- Name: admin_audit_log_audit_id_seq; Type: SEQUENCE; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.admin_audit_log ALTER COLUMN audit_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.admin_audit_log_audit_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 242 (class 1259 OID 24580)
-- Name: app_settings; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.app_settings (
    setting_key character varying(100) NOT NULL,
    setting_value jsonb NOT NULL,
    updated_by bigint,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.app_settings OWNER TO neondb_owner;

--
-- TOC entry 243 (class 1259 OID 24596)
-- Name: auth_sessions; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.auth_sessions (
    session_id_hash character(64) NOT NULL,
    user_id bigint NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    last_seen_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked_at timestamp with time zone,
    revoke_reason character varying(100),
    user_agent character varying(300) DEFAULT ''::character varying NOT NULL
);


ALTER TABLE public.auth_sessions OWNER TO neondb_owner;

--
-- TOC entry 258 (class 1259 OID 81920)
-- Name: coverage_feature_assignments; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.coverage_feature_assignments (
    coverage_feature_id bigint NOT NULL,
    student_id bigint NOT NULL,
    assigned_by bigint,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.coverage_feature_assignments OWNER TO neondb_owner;

--
-- TOC entry 259 (class 1259 OID 90112)
-- Name: coverage_feature_tasks; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.coverage_feature_tasks (
    coverage_feature_id bigint NOT NULL,
    objective character varying(240) DEFAULT ''::character varying NOT NULL,
    instructions text DEFAULT ''::text NOT NULL,
    updated_by bigint,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_coverage_feature_tasks_instructions_length CHECK ((char_length(instructions) <= 10000)),
    CONSTRAINT ck_coverage_feature_tasks_objective_length CHECK ((char_length((objective)::text) <= 240))
);


ALTER TABLE public.coverage_feature_tasks OWNER TO neondb_owner;

--
-- TOC entry 257 (class 1259 OID 66663)
-- Name: coverage_features; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.coverage_features (
    coverage_feature_id bigint NOT NULL,
    coverage_layer_id bigint NOT NULL,
    source_feature_key character varying(500) NOT NULL,
    feature_label character varying(500) NOT NULL,
    source_index integer NOT NULL,
    attributes jsonb DEFAULT '{}'::jsonb NOT NULL,
    geom public.geometry(MultiPolygon,25832) NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_coverage_features_source_index CHECK ((source_index >= 1)),
    CONSTRAINT ck_coverage_features_valid_geom CHECK (((NOT public.st_isempty(geom)) AND public.st_isvalid(geom)))
);


ALTER TABLE public.coverage_features OWNER TO neondb_owner;

--
-- TOC entry 256 (class 1259 OID 66662)
-- Name: coverage_features_coverage_feature_id_seq; Type: SEQUENCE; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.coverage_features ALTER COLUMN coverage_feature_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.coverage_features_coverage_feature_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 255 (class 1259 OID 66619)
-- Name: coverage_layers; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.coverage_layers (
    coverage_layer_id bigint NOT NULL,
    layer_name character varying(160) NOT NULL,
    version integer NOT NULL,
    source_filename character varying(255) NOT NULL,
    source_format character varying(24) NOT NULL,
    source_layer_name character varying(255) DEFAULT ''::character varying NOT NULL,
    source_crs text NOT NULL,
    target_srid integer DEFAULT 25832 NOT NULL,
    geometry_type character varying(32) DEFAULT 'MULTIPOLYGON'::character varying NOT NULL,
    feature_count bigint NOT NULL,
    source_sha256 character(64) NOT NULL,
    notes text DEFAULT ''::text NOT NULL,
    imported_by bigint,
    imported_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    is_suppressed boolean DEFAULT false NOT NULL,
    publish_token uuid,
    extent public.geometry(Polygon,25832),
    CONSTRAINT ck_coverage_layers_feature_count CHECK ((feature_count > 0)),
    CONSTRAINT ck_coverage_layers_format CHECK (((source_format)::text = ANY ((ARRAY['gpkg'::character varying, 'geojson'::character varying, 'shapefile_zip'::character varying])::text[]))),
    CONSTRAINT ck_coverage_layers_geometry_type CHECK (((geometry_type)::text = 'MULTIPOLYGON'::text)),
    CONSTRAINT ck_coverage_layers_name CHECK (((length(btrim((layer_name)::text)) >= 2) AND (length(btrim((layer_name)::text)) <= 160))),
    CONSTRAINT ck_coverage_layers_notes_length CHECK ((length(notes) <= 2000)),
    CONSTRAINT ck_coverage_layers_sha256 CHECK ((source_sha256 ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT ck_coverage_layers_target_srid CHECK ((target_srid = 25832)),
    CONSTRAINT ck_coverage_layers_version CHECK ((version >= 1))
);


ALTER TABLE public.coverage_layers OWNER TO neondb_owner;

--
-- TOC entry 254 (class 1259 OID 66618)
-- Name: coverage_layers_coverage_layer_id_seq; Type: SEQUENCE; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.coverage_layers ALTER COLUMN coverage_layer_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.coverage_layers_coverage_layer_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 248 (class 1259 OID 57345)
-- Name: gcp_context_categories; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcp_context_categories (
    context_category_id bigint NOT NULL,
    code character varying(64) NOT NULL,
    label character varying(120) NOT NULL,
    description text DEFAULT ''::text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    is_system boolean DEFAULT false NOT NULL,
    sort_order integer DEFAULT 100 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_gcp_context_categories_code CHECK (((code)::text ~ '^[A-Z][A-Z0-9_]{1,63}$'::text)),
    CONSTRAINT ck_gcp_context_categories_sort_order CHECK ((sort_order >= 0)),
    CONSTRAINT ck_gcp_context_legacy_not_active CHECK ((((code)::text <> 'LEGACY_UNRECORDED'::text) OR (is_active = false))),
    CONSTRAINT ck_gcp_context_other_always_active CHECK ((((code)::text <> 'OTHER'::text) OR (is_active = true)))
);


ALTER TABLE public.gcp_context_categories OWNER TO neondb_owner;

--
-- TOC entry 247 (class 1259 OID 57344)
-- Name: gcp_context_categories_context_category_id_seq; Type: SEQUENCE; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.gcp_context_categories ALTER COLUMN context_category_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.gcp_context_categories_context_category_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 246 (class 1259 OID 24640)
-- Name: gcp_schema_migrations; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcp_schema_migrations (
    version character varying(100) NOT NULL,
    applied_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.gcp_schema_migrations OWNER TO neondb_owner;

--
-- TOC entry 225 (class 1259 OID 16615)
-- Name: gcps; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps (
    gcp_id bigint NOT NULL,
    student_id bigint NOT NULL,
    reference_layer_id bigint NOT NULL,
    historical_layer_id bigint NOT NULL,
    reference_x double precision NOT NULL,
    reference_y double precision NOT NULL,
    reference_lon double precision NOT NULL,
    reference_lat double precision NOT NULL,
    historical_pixel double precision NOT NULL,
    historical_line double precision NOT NULL,
    historical_x double precision NOT NULL,
    historical_y double precision NOT NULL,
    historical_lon double precision NOT NULL,
    historical_lat double precision NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying NOT NULL,
    offset_m double precision DEFAULT 0.0 NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    context_category_id bigint DEFAULT 11 NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
)
PARTITION BY HASH (historical_layer_id);


ALTER TABLE public.gcps OWNER TO neondb_owner;

--
-- TOC entry 224 (class 1259 OID 16614)
-- Name: gcps_gcp_id_seq; Type: SEQUENCE; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.gcps ALTER COLUMN gcp_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.gcps_gcp_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 226 (class 1259 OID 16666)
-- Name: gcps_p00; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p00 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p00 OWNER TO neondb_owner;

--
-- TOC entry 227 (class 1259 OID 16711)
-- Name: gcps_p01; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p01 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p01 OWNER TO neondb_owner;

--
-- TOC entry 228 (class 1259 OID 16756)
-- Name: gcps_p02; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p02 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p02 OWNER TO neondb_owner;

--
-- TOC entry 229 (class 1259 OID 16801)
-- Name: gcps_p03; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p03 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p03 OWNER TO neondb_owner;

--
-- TOC entry 230 (class 1259 OID 16846)
-- Name: gcps_p04; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p04 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p04 OWNER TO neondb_owner;

--
-- TOC entry 231 (class 1259 OID 16891)
-- Name: gcps_p05; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p05 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p05 OWNER TO neondb_owner;

--
-- TOC entry 232 (class 1259 OID 16936)
-- Name: gcps_p06; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p06 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p06 OWNER TO neondb_owner;

--
-- TOC entry 233 (class 1259 OID 16981)
-- Name: gcps_p07; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p07 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p07 OWNER TO neondb_owner;

--
-- TOC entry 234 (class 1259 OID 17026)
-- Name: gcps_p08; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p08 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p08 OWNER TO neondb_owner;

--
-- TOC entry 235 (class 1259 OID 17071)
-- Name: gcps_p09; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p09 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p09 OWNER TO neondb_owner;

--
-- TOC entry 236 (class 1259 OID 17116)
-- Name: gcps_p10; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p10 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p10 OWNER TO neondb_owner;

--
-- TOC entry 237 (class 1259 OID 17161)
-- Name: gcps_p11; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p11 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p11 OWNER TO neondb_owner;

--
-- TOC entry 238 (class 1259 OID 17206)
-- Name: gcps_p12; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p12 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p12 OWNER TO neondb_owner;

--
-- TOC entry 239 (class 1259 OID 17251)
-- Name: gcps_p13; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p13 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p13 OWNER TO neondb_owner;

--
-- TOC entry 240 (class 1259 OID 17296)
-- Name: gcps_p14; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p14 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p14 OWNER TO neondb_owner;

--
-- TOC entry 241 (class 1259 OID 17341)
-- Name: gcps_p15; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.gcps_p15 (
    gcp_id bigint CONSTRAINT gcps_gcp_id_not_null NOT NULL,
    student_id bigint CONSTRAINT gcps_student_id_not_null NOT NULL,
    reference_layer_id bigint CONSTRAINT gcps_reference_layer_id_not_null NOT NULL,
    historical_layer_id bigint CONSTRAINT gcps_historical_layer_id_not_null NOT NULL,
    reference_x double precision CONSTRAINT gcps_reference_x_not_null NOT NULL,
    reference_y double precision CONSTRAINT gcps_reference_y_not_null NOT NULL,
    reference_lon double precision CONSTRAINT gcps_reference_lon_not_null NOT NULL,
    reference_lat double precision CONSTRAINT gcps_reference_lat_not_null NOT NULL,
    historical_pixel double precision CONSTRAINT gcps_historical_pixel_not_null NOT NULL,
    historical_line double precision CONSTRAINT gcps_historical_line_not_null NOT NULL,
    historical_x double precision CONSTRAINT gcps_historical_x_not_null NOT NULL,
    historical_y double precision CONSTRAINT gcps_historical_y_not_null NOT NULL,
    historical_lon double precision CONSTRAINT gcps_historical_lon_not_null NOT NULL,
    historical_lat double precision CONSTRAINT gcps_historical_lat_not_null NOT NULL,
    crs character varying(64) DEFAULT 'EPSG:25832'::character varying CONSTRAINT gcps_crs_not_null NOT NULL,
    offset_m double precision DEFAULT 0.0 CONSTRAINT gcps_offset_m_not_null NOT NULL,
    gcp_status character varying(20) DEFAULT 'confirmed'::character varying CONSTRAINT gcps_gcp_status_not_null NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT gcps_recorded_at_not_null NOT NULL,
    context_category_id bigint DEFAULT 11 CONSTRAINT gcps_context_category_id_not_null NOT NULL,
    context_remark text,
    CONSTRAINT ck_gcps_context_remark_length CHECK (((context_remark IS NULL) OR (length(context_remark) <= 2000))),
    CONSTRAINT ck_gcps_different_layers CHECK ((reference_layer_id <> historical_layer_id)),
    CONSTRAINT ck_gcps_historical_lat CHECK (((historical_lat >= ('-90.0'::numeric)::double precision) AND (historical_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_historical_lon CHECK (((historical_lon >= ('-180.0'::numeric)::double precision) AND (historical_lon <= (180.0)::double precision))),
    CONSTRAINT ck_gcps_line CHECK ((historical_line >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_offset CHECK ((offset_m >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_pixel CHECK ((historical_pixel >= (0.0)::double precision)),
    CONSTRAINT ck_gcps_reference_lat CHECK (((reference_lat >= ('-90.0'::numeric)::double precision) AND (reference_lat <= (90.0)::double precision))),
    CONSTRAINT ck_gcps_reference_lon CHECK (((reference_lon >= ('-180.0'::numeric)::double precision) AND (reference_lon <= (180.0)::double precision))),
    CONSTRAINT gcps_gcp_status_check CHECK (((gcp_status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])))
);


ALTER TABLE public.gcps_p15 OWNER TO neondb_owner;

--
-- TOC entry 223 (class 1259 OID 16590)
-- Name: layers; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.layers (
    layer_id bigint NOT NULL,
    layer_type character varying(20) NOT NULL,
    source_type character varying(20) NOT NULL,
    layer_filename text NOT NULL,
    sha256 character(64),
    crs character varying(64) NOT NULL,
    extent_xmin double precision,
    extent_ymin double precision,
    extent_xmax double precision,
    extent_ymax double precision,
    width integer,
    height integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_layers_dimensions CHECK ((((width IS NULL) AND (height IS NULL)) OR ((width IS NOT NULL) AND (height IS NOT NULL) AND (width > 0) AND (height > 0)))),
    CONSTRAINT ck_layers_extent CHECK ((((extent_xmin IS NULL) AND (extent_ymin IS NULL) AND (extent_xmax IS NULL) AND (extent_ymax IS NULL)) OR ((extent_xmin IS NOT NULL) AND (extent_ymin IS NOT NULL) AND (extent_xmax IS NOT NULL) AND (extent_ymax IS NOT NULL) AND (extent_xmin <= extent_xmax) AND (extent_ymin <= extent_ymax)))),
    CONSTRAINT ck_uploaded_layer_metadata CHECK ((((source_type)::text <> 'uploaded'::text) OR ((sha256 IS NOT NULL) AND (width IS NOT NULL) AND (height IS NOT NULL)))),
    CONSTRAINT layers_layer_type_check CHECK (((layer_type)::text = ANY ((ARRAY['reference'::character varying, 'historical'::character varying])::text[]))),
    CONSTRAINT layers_source_type_check CHECK (((source_type)::text = ANY ((ARRAY['uploaded'::character varying, 'basemap'::character varying])::text[])))
);


ALTER TABLE public.layers OWNER TO neondb_owner;

--
-- TOC entry 222 (class 1259 OID 16589)
-- Name: layers_layer_id_seq; Type: SEQUENCE; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.layers ALTER COLUMN layer_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.layers_layer_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 260 (class 1259 OID 122882)
-- Name: super_admin_bootstrap_guard; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.super_admin_bootstrap_guard (
    guard_id smallint NOT NULL,
    bootstrap_completed_at timestamp with time zone,
    bootstrapped_by bigint,
    promoted_user_id bigint,
    CONSTRAINT ck_super_admin_bootstrap_guard_state CHECK ((((bootstrap_completed_at IS NULL) AND (bootstrapped_by IS NULL) AND (promoted_user_id IS NULL)) OR ((bootstrap_completed_at IS NOT NULL) AND (bootstrapped_by IS NOT NULL) AND (promoted_user_id IS NOT NULL)))),
    CONSTRAINT super_admin_bootstrap_guard_guard_id_check CHECK ((guard_id = 1))
);


ALTER TABLE public.super_admin_bootstrap_guard OWNER TO neondb_owner;

--
-- TOC entry 221 (class 1259 OID 16568)
-- Name: users; Type: TABLE; Schema: public; Owner: neondb_owner
--

CREATE TABLE public.users (
    user_id bigint NOT NULL,
    username character varying(100) NOT NULL,
    email character varying(320) NOT NULL,
    password_hash text NOT NULL,
    user_role character varying(20) DEFAULT 'student'::character varying NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    must_change_password boolean DEFAULT false NOT NULL,
    CONSTRAINT ck_users_user_role CHECK (((user_role)::text = ANY ((ARRAY['student'::character varying, 'admin'::character varying, 'super_admin'::character varying])::text[])))
);


ALTER TABLE public.users OWNER TO neondb_owner;

--
-- TOC entry 220 (class 1259 OID 16567)
-- Name: users_user_id_seq; Type: SEQUENCE; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.users ALTER COLUMN user_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.users_user_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 4302 (class 0 OID 0)
-- Name: gcps_p00; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p00 FOR VALUES WITH (modulus 16, remainder 0);


--
-- TOC entry 4303 (class 0 OID 0)
-- Name: gcps_p01; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p01 FOR VALUES WITH (modulus 16, remainder 1);


--
-- TOC entry 4304 (class 0 OID 0)
-- Name: gcps_p02; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p02 FOR VALUES WITH (modulus 16, remainder 2);


--
-- TOC entry 4305 (class 0 OID 0)
-- Name: gcps_p03; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p03 FOR VALUES WITH (modulus 16, remainder 3);


--
-- TOC entry 4306 (class 0 OID 0)
-- Name: gcps_p04; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p04 FOR VALUES WITH (modulus 16, remainder 4);


--
-- TOC entry 4307 (class 0 OID 0)
-- Name: gcps_p05; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p05 FOR VALUES WITH (modulus 16, remainder 5);


--
-- TOC entry 4308 (class 0 OID 0)
-- Name: gcps_p06; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p06 FOR VALUES WITH (modulus 16, remainder 6);


--
-- TOC entry 4309 (class 0 OID 0)
-- Name: gcps_p07; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p07 FOR VALUES WITH (modulus 16, remainder 7);


--
-- TOC entry 4310 (class 0 OID 0)
-- Name: gcps_p08; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p08 FOR VALUES WITH (modulus 16, remainder 8);


--
-- TOC entry 4311 (class 0 OID 0)
-- Name: gcps_p09; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p09 FOR VALUES WITH (modulus 16, remainder 9);


--
-- TOC entry 4312 (class 0 OID 0)
-- Name: gcps_p10; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p10 FOR VALUES WITH (modulus 16, remainder 10);


--
-- TOC entry 4313 (class 0 OID 0)
-- Name: gcps_p11; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p11 FOR VALUES WITH (modulus 16, remainder 11);


--
-- TOC entry 4314 (class 0 OID 0)
-- Name: gcps_p12; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p12 FOR VALUES WITH (modulus 16, remainder 12);


--
-- TOC entry 4315 (class 0 OID 0)
-- Name: gcps_p13; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p13 FOR VALUES WITH (modulus 16, remainder 13);


--
-- TOC entry 4316 (class 0 OID 0)
-- Name: gcps_p14; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p14 FOR VALUES WITH (modulus 16, remainder 14);


--
-- TOC entry 4317 (class 0 OID 0)
-- Name: gcps_p15; Type: TABLE ATTACH; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps ATTACH PARTITION public.gcps_p15 FOR VALUES WITH (modulus 16, remainder 15);


--
-- TOC entry 4789 (class 2606 OID 24632)
-- Name: admin_audit_log admin_audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.admin_audit_log
    ADD CONSTRAINT admin_audit_log_pkey PRIMARY KEY (audit_id);


--
-- TOC entry 4782 (class 2606 OID 24590)
-- Name: app_settings app_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.app_settings
    ADD CONSTRAINT app_settings_pkey PRIMARY KEY (setting_key);


--
-- TOC entry 4784 (class 2606 OID 24609)
-- Name: auth_sessions auth_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.auth_sessions
    ADD CONSTRAINT auth_sessions_pkey PRIMARY KEY (session_id_hash);


--
-- TOC entry 4818 (class 2606 OID 90127)
-- Name: coverage_feature_tasks coverage_feature_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_feature_tasks
    ADD CONSTRAINT coverage_feature_tasks_pkey PRIMARY KEY (coverage_feature_id);


--
-- TOC entry 4808 (class 2606 OID 66681)
-- Name: coverage_features coverage_features_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_features
    ADD CONSTRAINT coverage_features_pkey PRIMARY KEY (coverage_feature_id);


--
-- TOC entry 4802 (class 2606 OID 66653)
-- Name: coverage_layers coverage_layers_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_layers
    ADD CONSTRAINT coverage_layers_pkey PRIMARY KEY (coverage_layer_id);


--
-- TOC entry 4795 (class 2606 OID 57370)
-- Name: gcp_context_categories gcp_context_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcp_context_categories
    ADD CONSTRAINT gcp_context_categories_pkey PRIMARY KEY (context_category_id);


--
-- TOC entry 4793 (class 2606 OID 24647)
-- Name: gcp_schema_migrations gcp_schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcp_schema_migrations
    ADD CONSTRAINT gcp_schema_migrations_pkey PRIMARY KEY (version);


--
-- TOC entry 4652 (class 2606 OID 16650)
-- Name: gcps pk_gcps; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps
    ADD CONSTRAINT pk_gcps PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4656 (class 2606 OID 16683)
-- Name: gcps_p00 gcps_p00_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p00
    ADD CONSTRAINT gcps_p00_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4664 (class 2606 OID 16728)
-- Name: gcps_p01 gcps_p01_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p01
    ADD CONSTRAINT gcps_p01_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4672 (class 2606 OID 16773)
-- Name: gcps_p02 gcps_p02_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p02
    ADD CONSTRAINT gcps_p02_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4680 (class 2606 OID 16818)
-- Name: gcps_p03 gcps_p03_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p03
    ADD CONSTRAINT gcps_p03_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4688 (class 2606 OID 16863)
-- Name: gcps_p04 gcps_p04_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p04
    ADD CONSTRAINT gcps_p04_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4696 (class 2606 OID 16908)
-- Name: gcps_p05 gcps_p05_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p05
    ADD CONSTRAINT gcps_p05_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4704 (class 2606 OID 16953)
-- Name: gcps_p06 gcps_p06_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p06
    ADD CONSTRAINT gcps_p06_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4712 (class 2606 OID 16998)
-- Name: gcps_p07 gcps_p07_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p07
    ADD CONSTRAINT gcps_p07_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4720 (class 2606 OID 17043)
-- Name: gcps_p08 gcps_p08_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p08
    ADD CONSTRAINT gcps_p08_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4728 (class 2606 OID 17088)
-- Name: gcps_p09 gcps_p09_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p09
    ADD CONSTRAINT gcps_p09_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4736 (class 2606 OID 17133)
-- Name: gcps_p10 gcps_p10_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p10
    ADD CONSTRAINT gcps_p10_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4744 (class 2606 OID 17178)
-- Name: gcps_p11 gcps_p11_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p11
    ADD CONSTRAINT gcps_p11_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4752 (class 2606 OID 17223)
-- Name: gcps_p12 gcps_p12_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p12
    ADD CONSTRAINT gcps_p12_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4760 (class 2606 OID 17268)
-- Name: gcps_p13 gcps_p13_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p13
    ADD CONSTRAINT gcps_p13_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4768 (class 2606 OID 17313)
-- Name: gcps_p14 gcps_p14_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p14
    ADD CONSTRAINT gcps_p14_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4776 (class 2606 OID 17358)
-- Name: gcps_p15 gcps_p15_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcps_p15
    ADD CONSTRAINT gcps_p15_pkey PRIMARY KEY (historical_layer_id, gcp_id);


--
-- TOC entry 4642 (class 2606 OID 16608)
-- Name: layers layers_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.layers
    ADD CONSTRAINT layers_pkey PRIMARY KEY (layer_id);


--
-- TOC entry 4816 (class 2606 OID 81928)
-- Name: coverage_feature_assignments pk_coverage_feature_assignments; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_feature_assignments
    ADD CONSTRAINT pk_coverage_feature_assignments PRIMARY KEY (coverage_feature_id, student_id);


--
-- TOC entry 4820 (class 2606 OID 122889)
-- Name: super_admin_bootstrap_guard super_admin_bootstrap_guard_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.super_admin_bootstrap_guard
    ADD CONSTRAINT super_admin_bootstrap_guard_pkey PRIMARY KEY (guard_id);


--
-- TOC entry 4813 (class 2606 OID 66683)
-- Name: coverage_features uq_coverage_features_source_key; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_features
    ADD CONSTRAINT uq_coverage_features_source_key UNIQUE (coverage_layer_id, source_feature_key);


--
-- TOC entry 4798 (class 2606 OID 57372)
-- Name: gcp_context_categories uq_gcp_context_categories_code; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.gcp_context_categories
    ADD CONSTRAINT uq_gcp_context_categories_code UNIQUE (code);


--
-- TOC entry 4644 (class 2606 OID 16610)
-- Name: layers uq_layers_sha256; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.layers
    ADD CONSTRAINT uq_layers_sha256 UNIQUE (sha256);


--
-- TOC entry 4631 (class 2606 OID 16588)
-- Name: users uq_users_email; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT uq_users_email UNIQUE (email);


--
-- TOC entry 4634 (class 2606 OID 16586)
-- Name: users uq_users_username; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT uq_users_username UNIQUE (username);


--
-- TOC entry 4637 (class 2606 OID 16584)
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (user_id);


--
-- TOC entry 4645 (class 1259 OID 57509)
-- Name: idx_gcps_context_category; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_gcps_context_category ON ONLY public.gcps USING btree (context_category_id);


--
-- TOC entry 4653 (class 1259 OID 57510)
-- Name: gcps_p00_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p00_context_category_id_idx ON public.gcps_p00 USING btree (context_category_id);


--
-- TOC entry 4647 (class 1259 OID 17420)
-- Name: idx_gcps_historical_student; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_gcps_historical_student ON ONLY public.gcps USING btree (historical_layer_id, student_id);


--
-- TOC entry 4654 (class 1259 OID 17421)
-- Name: gcps_p00_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p00_historical_layer_id_student_id_idx ON public.gcps_p00 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4648 (class 1259 OID 17386)
-- Name: idx_gcps_reference_layer; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_gcps_reference_layer ON ONLY public.gcps USING btree (reference_layer_id);


--
-- TOC entry 4657 (class 1259 OID 17387)
-- Name: gcps_p00_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p00_reference_layer_id_idx ON public.gcps_p00 USING btree (reference_layer_id);


--
-- TOC entry 4649 (class 1259 OID 204800)
-- Name: idx_gcps_reference_point_gix; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_gcps_reference_point_gix ON ONLY public.gcps USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4658 (class 1259 OID 204801)
-- Name: gcps_p00_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p00_st_setsrid_idx ON public.gcps_p00 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4646 (class 1259 OID 204817)
-- Name: idx_gcps_historical_point_gix; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_gcps_historical_point_gix ON ONLY public.gcps USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4659 (class 1259 OID 204818)
-- Name: gcps_p00_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p00_st_setsrid_idx1 ON public.gcps_p00 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4650 (class 1259 OID 17403)
-- Name: idx_gcps_student; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_gcps_student ON ONLY public.gcps USING btree (student_id);


--
-- TOC entry 4660 (class 1259 OID 17404)
-- Name: gcps_p00_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p00_student_id_idx ON public.gcps_p00 USING btree (student_id);


--
-- TOC entry 4661 (class 1259 OID 57511)
-- Name: gcps_p01_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p01_context_category_id_idx ON public.gcps_p01 USING btree (context_category_id);


--
-- TOC entry 4662 (class 1259 OID 17422)
-- Name: gcps_p01_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p01_historical_layer_id_student_id_idx ON public.gcps_p01 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4665 (class 1259 OID 17388)
-- Name: gcps_p01_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p01_reference_layer_id_idx ON public.gcps_p01 USING btree (reference_layer_id);


--
-- TOC entry 4666 (class 1259 OID 204802)
-- Name: gcps_p01_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p01_st_setsrid_idx ON public.gcps_p01 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4667 (class 1259 OID 204819)
-- Name: gcps_p01_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p01_st_setsrid_idx1 ON public.gcps_p01 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4668 (class 1259 OID 17405)
-- Name: gcps_p01_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p01_student_id_idx ON public.gcps_p01 USING btree (student_id);


--
-- TOC entry 4669 (class 1259 OID 57512)
-- Name: gcps_p02_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p02_context_category_id_idx ON public.gcps_p02 USING btree (context_category_id);


--
-- TOC entry 4670 (class 1259 OID 17423)
-- Name: gcps_p02_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p02_historical_layer_id_student_id_idx ON public.gcps_p02 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4673 (class 1259 OID 17389)
-- Name: gcps_p02_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p02_reference_layer_id_idx ON public.gcps_p02 USING btree (reference_layer_id);


--
-- TOC entry 4674 (class 1259 OID 204803)
-- Name: gcps_p02_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p02_st_setsrid_idx ON public.gcps_p02 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4675 (class 1259 OID 204820)
-- Name: gcps_p02_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p02_st_setsrid_idx1 ON public.gcps_p02 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4676 (class 1259 OID 17406)
-- Name: gcps_p02_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p02_student_id_idx ON public.gcps_p02 USING btree (student_id);


--
-- TOC entry 4677 (class 1259 OID 57513)
-- Name: gcps_p03_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p03_context_category_id_idx ON public.gcps_p03 USING btree (context_category_id);


--
-- TOC entry 4678 (class 1259 OID 17424)
-- Name: gcps_p03_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p03_historical_layer_id_student_id_idx ON public.gcps_p03 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4681 (class 1259 OID 17390)
-- Name: gcps_p03_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p03_reference_layer_id_idx ON public.gcps_p03 USING btree (reference_layer_id);


--
-- TOC entry 4682 (class 1259 OID 204804)
-- Name: gcps_p03_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p03_st_setsrid_idx ON public.gcps_p03 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4683 (class 1259 OID 204821)
-- Name: gcps_p03_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p03_st_setsrid_idx1 ON public.gcps_p03 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4684 (class 1259 OID 17407)
-- Name: gcps_p03_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p03_student_id_idx ON public.gcps_p03 USING btree (student_id);


--
-- TOC entry 4685 (class 1259 OID 57514)
-- Name: gcps_p04_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p04_context_category_id_idx ON public.gcps_p04 USING btree (context_category_id);


--
-- TOC entry 4686 (class 1259 OID 17425)
-- Name: gcps_p04_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p04_historical_layer_id_student_id_idx ON public.gcps_p04 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4689 (class 1259 OID 17391)
-- Name: gcps_p04_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p04_reference_layer_id_idx ON public.gcps_p04 USING btree (reference_layer_id);


--
-- TOC entry 4690 (class 1259 OID 204805)
-- Name: gcps_p04_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p04_st_setsrid_idx ON public.gcps_p04 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4691 (class 1259 OID 204822)
-- Name: gcps_p04_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p04_st_setsrid_idx1 ON public.gcps_p04 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4692 (class 1259 OID 17408)
-- Name: gcps_p04_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p04_student_id_idx ON public.gcps_p04 USING btree (student_id);


--
-- TOC entry 4693 (class 1259 OID 57515)
-- Name: gcps_p05_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p05_context_category_id_idx ON public.gcps_p05 USING btree (context_category_id);


--
-- TOC entry 4694 (class 1259 OID 17426)
-- Name: gcps_p05_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p05_historical_layer_id_student_id_idx ON public.gcps_p05 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4697 (class 1259 OID 17392)
-- Name: gcps_p05_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p05_reference_layer_id_idx ON public.gcps_p05 USING btree (reference_layer_id);


--
-- TOC entry 4698 (class 1259 OID 204806)
-- Name: gcps_p05_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p05_st_setsrid_idx ON public.gcps_p05 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4699 (class 1259 OID 204823)
-- Name: gcps_p05_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p05_st_setsrid_idx1 ON public.gcps_p05 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4700 (class 1259 OID 17409)
-- Name: gcps_p05_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p05_student_id_idx ON public.gcps_p05 USING btree (student_id);


--
-- TOC entry 4701 (class 1259 OID 57516)
-- Name: gcps_p06_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p06_context_category_id_idx ON public.gcps_p06 USING btree (context_category_id);


--
-- TOC entry 4702 (class 1259 OID 17427)
-- Name: gcps_p06_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p06_historical_layer_id_student_id_idx ON public.gcps_p06 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4705 (class 1259 OID 17393)
-- Name: gcps_p06_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p06_reference_layer_id_idx ON public.gcps_p06 USING btree (reference_layer_id);


--
-- TOC entry 4706 (class 1259 OID 204807)
-- Name: gcps_p06_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p06_st_setsrid_idx ON public.gcps_p06 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4707 (class 1259 OID 204824)
-- Name: gcps_p06_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p06_st_setsrid_idx1 ON public.gcps_p06 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4708 (class 1259 OID 17410)
-- Name: gcps_p06_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p06_student_id_idx ON public.gcps_p06 USING btree (student_id);


--
-- TOC entry 4709 (class 1259 OID 57517)
-- Name: gcps_p07_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p07_context_category_id_idx ON public.gcps_p07 USING btree (context_category_id);


--
-- TOC entry 4710 (class 1259 OID 17428)
-- Name: gcps_p07_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p07_historical_layer_id_student_id_idx ON public.gcps_p07 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4713 (class 1259 OID 17394)
-- Name: gcps_p07_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p07_reference_layer_id_idx ON public.gcps_p07 USING btree (reference_layer_id);


--
-- TOC entry 4714 (class 1259 OID 204808)
-- Name: gcps_p07_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p07_st_setsrid_idx ON public.gcps_p07 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4715 (class 1259 OID 204825)
-- Name: gcps_p07_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p07_st_setsrid_idx1 ON public.gcps_p07 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4716 (class 1259 OID 17411)
-- Name: gcps_p07_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p07_student_id_idx ON public.gcps_p07 USING btree (student_id);


--
-- TOC entry 4717 (class 1259 OID 57518)
-- Name: gcps_p08_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p08_context_category_id_idx ON public.gcps_p08 USING btree (context_category_id);


--
-- TOC entry 4718 (class 1259 OID 17429)
-- Name: gcps_p08_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p08_historical_layer_id_student_id_idx ON public.gcps_p08 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4721 (class 1259 OID 17395)
-- Name: gcps_p08_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p08_reference_layer_id_idx ON public.gcps_p08 USING btree (reference_layer_id);


--
-- TOC entry 4722 (class 1259 OID 204809)
-- Name: gcps_p08_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p08_st_setsrid_idx ON public.gcps_p08 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4723 (class 1259 OID 204826)
-- Name: gcps_p08_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p08_st_setsrid_idx1 ON public.gcps_p08 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4724 (class 1259 OID 17412)
-- Name: gcps_p08_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p08_student_id_idx ON public.gcps_p08 USING btree (student_id);


--
-- TOC entry 4725 (class 1259 OID 57519)
-- Name: gcps_p09_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p09_context_category_id_idx ON public.gcps_p09 USING btree (context_category_id);


--
-- TOC entry 4726 (class 1259 OID 17430)
-- Name: gcps_p09_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p09_historical_layer_id_student_id_idx ON public.gcps_p09 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4729 (class 1259 OID 17396)
-- Name: gcps_p09_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p09_reference_layer_id_idx ON public.gcps_p09 USING btree (reference_layer_id);


--
-- TOC entry 4730 (class 1259 OID 204810)
-- Name: gcps_p09_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p09_st_setsrid_idx ON public.gcps_p09 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4731 (class 1259 OID 204827)
-- Name: gcps_p09_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p09_st_setsrid_idx1 ON public.gcps_p09 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4732 (class 1259 OID 17413)
-- Name: gcps_p09_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p09_student_id_idx ON public.gcps_p09 USING btree (student_id);


--
-- TOC entry 4733 (class 1259 OID 57520)
-- Name: gcps_p10_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p10_context_category_id_idx ON public.gcps_p10 USING btree (context_category_id);


--
-- TOC entry 4734 (class 1259 OID 17431)
-- Name: gcps_p10_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p10_historical_layer_id_student_id_idx ON public.gcps_p10 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4737 (class 1259 OID 17397)
-- Name: gcps_p10_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p10_reference_layer_id_idx ON public.gcps_p10 USING btree (reference_layer_id);


--
-- TOC entry 4738 (class 1259 OID 204811)
-- Name: gcps_p10_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p10_st_setsrid_idx ON public.gcps_p10 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4739 (class 1259 OID 204828)
-- Name: gcps_p10_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p10_st_setsrid_idx1 ON public.gcps_p10 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4740 (class 1259 OID 17414)
-- Name: gcps_p10_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p10_student_id_idx ON public.gcps_p10 USING btree (student_id);


--
-- TOC entry 4741 (class 1259 OID 57521)
-- Name: gcps_p11_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p11_context_category_id_idx ON public.gcps_p11 USING btree (context_category_id);


--
-- TOC entry 4742 (class 1259 OID 17432)
-- Name: gcps_p11_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p11_historical_layer_id_student_id_idx ON public.gcps_p11 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4745 (class 1259 OID 17398)
-- Name: gcps_p11_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p11_reference_layer_id_idx ON public.gcps_p11 USING btree (reference_layer_id);


--
-- TOC entry 4746 (class 1259 OID 204812)
-- Name: gcps_p11_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p11_st_setsrid_idx ON public.gcps_p11 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4747 (class 1259 OID 204829)
-- Name: gcps_p11_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p11_st_setsrid_idx1 ON public.gcps_p11 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4748 (class 1259 OID 17415)
-- Name: gcps_p11_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p11_student_id_idx ON public.gcps_p11 USING btree (student_id);


--
-- TOC entry 4749 (class 1259 OID 57522)
-- Name: gcps_p12_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p12_context_category_id_idx ON public.gcps_p12 USING btree (context_category_id);


--
-- TOC entry 4750 (class 1259 OID 17433)
-- Name: gcps_p12_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p12_historical_layer_id_student_id_idx ON public.gcps_p12 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4753 (class 1259 OID 17399)
-- Name: gcps_p12_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p12_reference_layer_id_idx ON public.gcps_p12 USING btree (reference_layer_id);


--
-- TOC entry 4754 (class 1259 OID 204813)
-- Name: gcps_p12_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p12_st_setsrid_idx ON public.gcps_p12 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4755 (class 1259 OID 204830)
-- Name: gcps_p12_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p12_st_setsrid_idx1 ON public.gcps_p12 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4756 (class 1259 OID 17416)
-- Name: gcps_p12_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p12_student_id_idx ON public.gcps_p12 USING btree (student_id);


--
-- TOC entry 4757 (class 1259 OID 57523)
-- Name: gcps_p13_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p13_context_category_id_idx ON public.gcps_p13 USING btree (context_category_id);


--
-- TOC entry 4758 (class 1259 OID 17434)
-- Name: gcps_p13_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p13_historical_layer_id_student_id_idx ON public.gcps_p13 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4761 (class 1259 OID 17400)
-- Name: gcps_p13_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p13_reference_layer_id_idx ON public.gcps_p13 USING btree (reference_layer_id);


--
-- TOC entry 4762 (class 1259 OID 204814)
-- Name: gcps_p13_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p13_st_setsrid_idx ON public.gcps_p13 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4763 (class 1259 OID 204831)
-- Name: gcps_p13_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p13_st_setsrid_idx1 ON public.gcps_p13 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4764 (class 1259 OID 17417)
-- Name: gcps_p13_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p13_student_id_idx ON public.gcps_p13 USING btree (student_id);


--
-- TOC entry 4765 (class 1259 OID 57524)
-- Name: gcps_p14_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p14_context_category_id_idx ON public.gcps_p14 USING btree (context_category_id);


--
-- TOC entry 4766 (class 1259 OID 17435)
-- Name: gcps_p14_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p14_historical_layer_id_student_id_idx ON public.gcps_p14 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4769 (class 1259 OID 17401)
-- Name: gcps_p14_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p14_reference_layer_id_idx ON public.gcps_p14 USING btree (reference_layer_id);


--
-- TOC entry 4770 (class 1259 OID 204815)
-- Name: gcps_p14_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p14_st_setsrid_idx ON public.gcps_p14 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4771 (class 1259 OID 204832)
-- Name: gcps_p14_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p14_st_setsrid_idx1 ON public.gcps_p14 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4772 (class 1259 OID 17418)
-- Name: gcps_p14_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p14_student_id_idx ON public.gcps_p14 USING btree (student_id);


--
-- TOC entry 4773 (class 1259 OID 57525)
-- Name: gcps_p15_context_category_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p15_context_category_id_idx ON public.gcps_p15 USING btree (context_category_id);


--
-- TOC entry 4774 (class 1259 OID 17436)
-- Name: gcps_p15_historical_layer_id_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p15_historical_layer_id_student_id_idx ON public.gcps_p15 USING btree (historical_layer_id, student_id);


--
-- TOC entry 4777 (class 1259 OID 17402)
-- Name: gcps_p15_reference_layer_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p15_reference_layer_id_idx ON public.gcps_p15 USING btree (reference_layer_id);


--
-- TOC entry 4778 (class 1259 OID 204816)
-- Name: gcps_p15_st_setsrid_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p15_st_setsrid_idx ON public.gcps_p15 USING gist (public.st_setsrid(public.st_makepoint(reference_lon, reference_lat), 4326));


--
-- TOC entry 4779 (class 1259 OID 204833)
-- Name: gcps_p15_st_setsrid_idx1; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p15_st_setsrid_idx1 ON public.gcps_p15 USING gist (public.st_setsrid(public.st_makepoint(historical_lon, historical_lat), 4326));


--
-- TOC entry 4780 (class 1259 OID 17419)
-- Name: gcps_p15_student_id_idx; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX gcps_p15_student_id_idx ON public.gcps_p15 USING btree (student_id);


--
-- TOC entry 4790 (class 1259 OID 24639)
-- Name: idx_admin_audit_actor; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_admin_audit_actor ON public.admin_audit_log USING btree (actor_user_id, created_at DESC);


--
-- TOC entry 4791 (class 1259 OID 24638)
-- Name: idx_admin_audit_created_at; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_admin_audit_created_at ON public.admin_audit_log USING btree (created_at DESC);


--
-- TOC entry 4785 (class 1259 OID 24617)
-- Name: idx_auth_sessions_active_last_seen; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_auth_sessions_active_last_seen ON public.auth_sessions USING btree (last_seen_at DESC) WHERE (revoked_at IS NULL);


--
-- TOC entry 4786 (class 1259 OID 24616)
-- Name: idx_auth_sessions_expiry; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_auth_sessions_expiry ON public.auth_sessions USING btree (expires_at);


--
-- TOC entry 4787 (class 1259 OID 24615)
-- Name: idx_auth_sessions_user_expiry; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_auth_sessions_user_expiry ON public.auth_sessions USING btree (user_id, expires_at) WHERE (revoked_at IS NULL);


--
-- TOC entry 4814 (class 1259 OID 81944)
-- Name: idx_coverage_feature_assignments_student_feature; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_coverage_feature_assignments_student_feature ON public.coverage_feature_assignments USING btree (student_id, coverage_feature_id);


--
-- TOC entry 4809 (class 1259 OID 66690)
-- Name: idx_coverage_features_geom; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_coverage_features_geom ON public.coverage_features USING gist (geom);


--
-- TOC entry 4810 (class 1259 OID 66689)
-- Name: idx_coverage_features_layer; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_coverage_features_layer ON public.coverage_features USING btree (coverage_layer_id);


--
-- TOC entry 4811 (class 1259 OID 73731)
-- Name: idx_coverage_features_layer_feature; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_coverage_features_layer_feature ON public.coverage_features USING btree (coverage_layer_id, coverage_feature_id);


--
-- TOC entry 4803 (class 1259 OID 66661)
-- Name: idx_coverage_layers_name_imported; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_coverage_layers_name_imported ON public.coverage_layers USING btree (lower((layer_name)::text), imported_at DESC);


--
-- TOC entry 4796 (class 1259 OID 57526)
-- Name: idx_gcp_context_categories_active_order; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_gcp_context_categories_active_order ON public.gcp_context_categories USING btree (is_active, sort_order, label);


--
-- TOC entry 4638 (class 1259 OID 16613)
-- Name: idx_layers_sha256; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_layers_sha256 ON public.layers USING btree (sha256);


--
-- TOC entry 4639 (class 1259 OID 16612)
-- Name: idx_layers_source_type; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_layers_source_type ON public.layers USING btree (source_type);


--
-- TOC entry 4640 (class 1259 OID 16611)
-- Name: idx_layers_type; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_layers_type ON public.layers USING btree (layer_type);


--
-- TOC entry 4629 (class 1259 OID 122900)
-- Name: idx_users_active_super_admin; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE INDEX idx_users_active_super_admin ON public.users USING btree (user_id) WHERE (((user_role)::text = 'super_admin'::text) AND (is_active = true));


--
-- TOC entry 4804 (class 1259 OID 66659)
-- Name: uq_coverage_layers_name_version; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE UNIQUE INDEX uq_coverage_layers_name_version ON public.coverage_layers USING btree (lower((layer_name)::text), version);


--
-- TOC entry 4805 (class 1259 OID 66660)
-- Name: uq_coverage_layers_one_active_version; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE UNIQUE INDEX uq_coverage_layers_one_active_version ON public.coverage_layers USING btree (lower((layer_name)::text)) WHERE (is_active = true);


--
-- TOC entry 4806 (class 1259 OID 73730)
-- Name: uq_coverage_layers_publish_token; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE UNIQUE INDEX uq_coverage_layers_publish_token ON public.coverage_layers USING btree (publish_token) WHERE (publish_token IS NOT NULL);


--
-- TOC entry 4632 (class 1259 OID 24579)
-- Name: uq_users_email_lower; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE UNIQUE INDEX uq_users_email_lower ON public.users USING btree (lower((email)::text));


--
-- TOC entry 4635 (class 1259 OID 24578)
-- Name: uq_users_username_lower; Type: INDEX; Schema: public; Owner: neondb_owner
--

CREATE UNIQUE INDEX uq_users_username_lower ON public.users USING btree (lower((username)::text));


--
-- TOC entry 4821 (class 0 OID 0)
-- Name: gcps_p00_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p00_context_category_id_idx;


--
-- TOC entry 4822 (class 0 OID 0)
-- Name: gcps_p00_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p00_historical_layer_id_student_id_idx;


--
-- TOC entry 4823 (class 0 OID 0)
-- Name: gcps_p00_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p00_pkey;


--
-- TOC entry 4824 (class 0 OID 0)
-- Name: gcps_p00_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p00_reference_layer_id_idx;


--
-- TOC entry 4825 (class 0 OID 0)
-- Name: gcps_p00_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p00_st_setsrid_idx;


--
-- TOC entry 4826 (class 0 OID 0)
-- Name: gcps_p00_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p00_st_setsrid_idx1;


--
-- TOC entry 4827 (class 0 OID 0)
-- Name: gcps_p00_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p00_student_id_idx;


--
-- TOC entry 4828 (class 0 OID 0)
-- Name: gcps_p01_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p01_context_category_id_idx;


--
-- TOC entry 4829 (class 0 OID 0)
-- Name: gcps_p01_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p01_historical_layer_id_student_id_idx;


--
-- TOC entry 4830 (class 0 OID 0)
-- Name: gcps_p01_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p01_pkey;


--
-- TOC entry 4831 (class 0 OID 0)
-- Name: gcps_p01_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p01_reference_layer_id_idx;


--
-- TOC entry 4832 (class 0 OID 0)
-- Name: gcps_p01_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p01_st_setsrid_idx;


--
-- TOC entry 4833 (class 0 OID 0)
-- Name: gcps_p01_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p01_st_setsrid_idx1;


--
-- TOC entry 4834 (class 0 OID 0)
-- Name: gcps_p01_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p01_student_id_idx;


--
-- TOC entry 4835 (class 0 OID 0)
-- Name: gcps_p02_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p02_context_category_id_idx;


--
-- TOC entry 4836 (class 0 OID 0)
-- Name: gcps_p02_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p02_historical_layer_id_student_id_idx;


--
-- TOC entry 4837 (class 0 OID 0)
-- Name: gcps_p02_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p02_pkey;


--
-- TOC entry 4838 (class 0 OID 0)
-- Name: gcps_p02_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p02_reference_layer_id_idx;


--
-- TOC entry 4839 (class 0 OID 0)
-- Name: gcps_p02_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p02_st_setsrid_idx;


--
-- TOC entry 4840 (class 0 OID 0)
-- Name: gcps_p02_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p02_st_setsrid_idx1;


--
-- TOC entry 4841 (class 0 OID 0)
-- Name: gcps_p02_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p02_student_id_idx;


--
-- TOC entry 4842 (class 0 OID 0)
-- Name: gcps_p03_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p03_context_category_id_idx;


--
-- TOC entry 4843 (class 0 OID 0)
-- Name: gcps_p03_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p03_historical_layer_id_student_id_idx;


--
-- TOC entry 4844 (class 0 OID 0)
-- Name: gcps_p03_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p03_pkey;


--
-- TOC entry 4845 (class 0 OID 0)
-- Name: gcps_p03_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p03_reference_layer_id_idx;


--
-- TOC entry 4846 (class 0 OID 0)
-- Name: gcps_p03_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p03_st_setsrid_idx;


--
-- TOC entry 4847 (class 0 OID 0)
-- Name: gcps_p03_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p03_st_setsrid_idx1;


--
-- TOC entry 4848 (class 0 OID 0)
-- Name: gcps_p03_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p03_student_id_idx;


--
-- TOC entry 4849 (class 0 OID 0)
-- Name: gcps_p04_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p04_context_category_id_idx;


--
-- TOC entry 4850 (class 0 OID 0)
-- Name: gcps_p04_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p04_historical_layer_id_student_id_idx;


--
-- TOC entry 4851 (class 0 OID 0)
-- Name: gcps_p04_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p04_pkey;


--
-- TOC entry 4852 (class 0 OID 0)
-- Name: gcps_p04_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p04_reference_layer_id_idx;


--
-- TOC entry 4853 (class 0 OID 0)
-- Name: gcps_p04_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p04_st_setsrid_idx;


--
-- TOC entry 4854 (class 0 OID 0)
-- Name: gcps_p04_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p04_st_setsrid_idx1;


--
-- TOC entry 4855 (class 0 OID 0)
-- Name: gcps_p04_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p04_student_id_idx;


--
-- TOC entry 4856 (class 0 OID 0)
-- Name: gcps_p05_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p05_context_category_id_idx;


--
-- TOC entry 4857 (class 0 OID 0)
-- Name: gcps_p05_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p05_historical_layer_id_student_id_idx;


--
-- TOC entry 4858 (class 0 OID 0)
-- Name: gcps_p05_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p05_pkey;


--
-- TOC entry 4859 (class 0 OID 0)
-- Name: gcps_p05_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p05_reference_layer_id_idx;


--
-- TOC entry 4860 (class 0 OID 0)
-- Name: gcps_p05_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p05_st_setsrid_idx;


--
-- TOC entry 4861 (class 0 OID 0)
-- Name: gcps_p05_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p05_st_setsrid_idx1;


--
-- TOC entry 4862 (class 0 OID 0)
-- Name: gcps_p05_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p05_student_id_idx;


--
-- TOC entry 4863 (class 0 OID 0)
-- Name: gcps_p06_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p06_context_category_id_idx;


--
-- TOC entry 4864 (class 0 OID 0)
-- Name: gcps_p06_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p06_historical_layer_id_student_id_idx;


--
-- TOC entry 4865 (class 0 OID 0)
-- Name: gcps_p06_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p06_pkey;


--
-- TOC entry 4866 (class 0 OID 0)
-- Name: gcps_p06_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p06_reference_layer_id_idx;


--
-- TOC entry 4867 (class 0 OID 0)
-- Name: gcps_p06_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p06_st_setsrid_idx;


--
-- TOC entry 4868 (class 0 OID 0)
-- Name: gcps_p06_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p06_st_setsrid_idx1;


--
-- TOC entry 4869 (class 0 OID 0)
-- Name: gcps_p06_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p06_student_id_idx;


--
-- TOC entry 4870 (class 0 OID 0)
-- Name: gcps_p07_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p07_context_category_id_idx;


--
-- TOC entry 4871 (class 0 OID 0)
-- Name: gcps_p07_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p07_historical_layer_id_student_id_idx;


--
-- TOC entry 4872 (class 0 OID 0)
-- Name: gcps_p07_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p07_pkey;


--
-- TOC entry 4873 (class 0 OID 0)
-- Name: gcps_p07_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p07_reference_layer_id_idx;


--
-- TOC entry 4874 (class 0 OID 0)
-- Name: gcps_p07_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p07_st_setsrid_idx;


--
-- TOC entry 4875 (class 0 OID 0)
-- Name: gcps_p07_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p07_st_setsrid_idx1;


--
-- TOC entry 4876 (class 0 OID 0)
-- Name: gcps_p07_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p07_student_id_idx;


--
-- TOC entry 4877 (class 0 OID 0)
-- Name: gcps_p08_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p08_context_category_id_idx;


--
-- TOC entry 4878 (class 0 OID 0)
-- Name: gcps_p08_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p08_historical_layer_id_student_id_idx;


--
-- TOC entry 4879 (class 0 OID 0)
-- Name: gcps_p08_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p08_pkey;


--
-- TOC entry 4880 (class 0 OID 0)
-- Name: gcps_p08_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p08_reference_layer_id_idx;


--
-- TOC entry 4881 (class 0 OID 0)
-- Name: gcps_p08_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p08_st_setsrid_idx;


--
-- TOC entry 4882 (class 0 OID 0)
-- Name: gcps_p08_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p08_st_setsrid_idx1;


--
-- TOC entry 4883 (class 0 OID 0)
-- Name: gcps_p08_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p08_student_id_idx;


--
-- TOC entry 4884 (class 0 OID 0)
-- Name: gcps_p09_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p09_context_category_id_idx;


--
-- TOC entry 4885 (class 0 OID 0)
-- Name: gcps_p09_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p09_historical_layer_id_student_id_idx;


--
-- TOC entry 4886 (class 0 OID 0)
-- Name: gcps_p09_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p09_pkey;


--
-- TOC entry 4887 (class 0 OID 0)
-- Name: gcps_p09_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p09_reference_layer_id_idx;


--
-- TOC entry 4888 (class 0 OID 0)
-- Name: gcps_p09_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p09_st_setsrid_idx;


--
-- TOC entry 4889 (class 0 OID 0)
-- Name: gcps_p09_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p09_st_setsrid_idx1;


--
-- TOC entry 4890 (class 0 OID 0)
-- Name: gcps_p09_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p09_student_id_idx;


--
-- TOC entry 4891 (class 0 OID 0)
-- Name: gcps_p10_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p10_context_category_id_idx;


--
-- TOC entry 4892 (class 0 OID 0)
-- Name: gcps_p10_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p10_historical_layer_id_student_id_idx;


--
-- TOC entry 4893 (class 0 OID 0)
-- Name: gcps_p10_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p10_pkey;


--
-- TOC entry 4894 (class 0 OID 0)
-- Name: gcps_p10_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p10_reference_layer_id_idx;


--
-- TOC entry 4895 (class 0 OID 0)
-- Name: gcps_p10_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p10_st_setsrid_idx;


--
-- TOC entry 4896 (class 0 OID 0)
-- Name: gcps_p10_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p10_st_setsrid_idx1;


--
-- TOC entry 4897 (class 0 OID 0)
-- Name: gcps_p10_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p10_student_id_idx;


--
-- TOC entry 4898 (class 0 OID 0)
-- Name: gcps_p11_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p11_context_category_id_idx;


--
-- TOC entry 4899 (class 0 OID 0)
-- Name: gcps_p11_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p11_historical_layer_id_student_id_idx;


--
-- TOC entry 4900 (class 0 OID 0)
-- Name: gcps_p11_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p11_pkey;


--
-- TOC entry 4901 (class 0 OID 0)
-- Name: gcps_p11_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p11_reference_layer_id_idx;


--
-- TOC entry 4902 (class 0 OID 0)
-- Name: gcps_p11_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p11_st_setsrid_idx;


--
-- TOC entry 4903 (class 0 OID 0)
-- Name: gcps_p11_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p11_st_setsrid_idx1;


--
-- TOC entry 4904 (class 0 OID 0)
-- Name: gcps_p11_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p11_student_id_idx;


--
-- TOC entry 4905 (class 0 OID 0)
-- Name: gcps_p12_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p12_context_category_id_idx;


--
-- TOC entry 4906 (class 0 OID 0)
-- Name: gcps_p12_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p12_historical_layer_id_student_id_idx;


--
-- TOC entry 4907 (class 0 OID 0)
-- Name: gcps_p12_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p12_pkey;


--
-- TOC entry 4908 (class 0 OID 0)
-- Name: gcps_p12_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p12_reference_layer_id_idx;


--
-- TOC entry 4909 (class 0 OID 0)
-- Name: gcps_p12_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p12_st_setsrid_idx;


--
-- TOC entry 4910 (class 0 OID 0)
-- Name: gcps_p12_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p12_st_setsrid_idx1;


--
-- TOC entry 4911 (class 0 OID 0)
-- Name: gcps_p12_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p12_student_id_idx;


--
-- TOC entry 4912 (class 0 OID 0)
-- Name: gcps_p13_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p13_context_category_id_idx;


--
-- TOC entry 4913 (class 0 OID 0)
-- Name: gcps_p13_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p13_historical_layer_id_student_id_idx;


--
-- TOC entry 4914 (class 0 OID 0)
-- Name: gcps_p13_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p13_pkey;


--
-- TOC entry 4915 (class 0 OID 0)
-- Name: gcps_p13_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p13_reference_layer_id_idx;


--
-- TOC entry 4916 (class 0 OID 0)
-- Name: gcps_p13_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p13_st_setsrid_idx;


--
-- TOC entry 4917 (class 0 OID 0)
-- Name: gcps_p13_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p13_st_setsrid_idx1;


--
-- TOC entry 4918 (class 0 OID 0)
-- Name: gcps_p13_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p13_student_id_idx;


--
-- TOC entry 4919 (class 0 OID 0)
-- Name: gcps_p14_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p14_context_category_id_idx;


--
-- TOC entry 4920 (class 0 OID 0)
-- Name: gcps_p14_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p14_historical_layer_id_student_id_idx;


--
-- TOC entry 4921 (class 0 OID 0)
-- Name: gcps_p14_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p14_pkey;


--
-- TOC entry 4922 (class 0 OID 0)
-- Name: gcps_p14_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p14_reference_layer_id_idx;


--
-- TOC entry 4923 (class 0 OID 0)
-- Name: gcps_p14_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p14_st_setsrid_idx;


--
-- TOC entry 4924 (class 0 OID 0)
-- Name: gcps_p14_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p14_st_setsrid_idx1;


--
-- TOC entry 4925 (class 0 OID 0)
-- Name: gcps_p14_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p14_student_id_idx;


--
-- TOC entry 4926 (class 0 OID 0)
-- Name: gcps_p15_context_category_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_context_category ATTACH PARTITION public.gcps_p15_context_category_id_idx;


--
-- TOC entry 4927 (class 0 OID 0)
-- Name: gcps_p15_historical_layer_id_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_student ATTACH PARTITION public.gcps_p15_historical_layer_id_student_id_idx;


--
-- TOC entry 4928 (class 0 OID 0)
-- Name: gcps_p15_pkey; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.pk_gcps ATTACH PARTITION public.gcps_p15_pkey;


--
-- TOC entry 4929 (class 0 OID 0)
-- Name: gcps_p15_reference_layer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_layer ATTACH PARTITION public.gcps_p15_reference_layer_id_idx;


--
-- TOC entry 4930 (class 0 OID 0)
-- Name: gcps_p15_st_setsrid_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_reference_point_gix ATTACH PARTITION public.gcps_p15_st_setsrid_idx;


--
-- TOC entry 4931 (class 0 OID 0)
-- Name: gcps_p15_st_setsrid_idx1; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_historical_point_gix ATTACH PARTITION public.gcps_p15_st_setsrid_idx1;


--
-- TOC entry 4932 (class 0 OID 0)
-- Name: gcps_p15_student_id_idx; Type: INDEX ATTACH; Schema: public; Owner: neondb_owner
--

ALTER INDEX public.idx_gcps_student ATTACH PARTITION public.gcps_p15_student_id_idx;


--
-- TOC entry 4939 (class 2606 OID 24633)
-- Name: admin_audit_log admin_audit_log_actor_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.admin_audit_log
    ADD CONSTRAINT admin_audit_log_actor_user_id_fkey FOREIGN KEY (actor_user_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- TOC entry 4937 (class 2606 OID 24591)
-- Name: app_settings app_settings_updated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.app_settings
    ADD CONSTRAINT app_settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- TOC entry 4938 (class 2606 OID 24610)
-- Name: auth_sessions auth_sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.auth_sessions
    ADD CONSTRAINT auth_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4942 (class 2606 OID 81939)
-- Name: coverage_feature_assignments coverage_feature_assignments_assigned_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_feature_assignments
    ADD CONSTRAINT coverage_feature_assignments_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- TOC entry 4943 (class 2606 OID 81929)
-- Name: coverage_feature_assignments coverage_feature_assignments_coverage_feature_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_feature_assignments
    ADD CONSTRAINT coverage_feature_assignments_coverage_feature_id_fkey FOREIGN KEY (coverage_feature_id) REFERENCES public.coverage_features(coverage_feature_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 4944 (class 2606 OID 81934)
-- Name: coverage_feature_assignments coverage_feature_assignments_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_feature_assignments
    ADD CONSTRAINT coverage_feature_assignments_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4945 (class 2606 OID 90128)
-- Name: coverage_feature_tasks coverage_feature_tasks_coverage_feature_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_feature_tasks
    ADD CONSTRAINT coverage_feature_tasks_coverage_feature_id_fkey FOREIGN KEY (coverage_feature_id) REFERENCES public.coverage_features(coverage_feature_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 4946 (class 2606 OID 90133)
-- Name: coverage_feature_tasks coverage_feature_tasks_updated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_feature_tasks
    ADD CONSTRAINT coverage_feature_tasks_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- TOC entry 4941 (class 2606 OID 66684)
-- Name: coverage_features coverage_features_coverage_layer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_features
    ADD CONSTRAINT coverage_features_coverage_layer_id_fkey FOREIGN KEY (coverage_layer_id) REFERENCES public.coverage_layers(coverage_layer_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 4940 (class 2606 OID 66654)
-- Name: coverage_layers coverage_layers_imported_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.coverage_layers
    ADD CONSTRAINT coverage_layers_imported_by_fkey FOREIGN KEY (imported_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- TOC entry 4933 (class 2606 OID 57456)
-- Name: gcps fk_gcps_context_category; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.gcps
    ADD CONSTRAINT fk_gcps_context_category FOREIGN KEY (context_category_id) REFERENCES public.gcp_context_categories(context_category_id) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- TOC entry 4934 (class 2606 OID 16661)
-- Name: gcps fk_gcps_historical_layer; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.gcps
    ADD CONSTRAINT fk_gcps_historical_layer FOREIGN KEY (historical_layer_id) REFERENCES public.layers(layer_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4935 (class 2606 OID 16656)
-- Name: gcps fk_gcps_reference_layer; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.gcps
    ADD CONSTRAINT fk_gcps_reference_layer FOREIGN KEY (reference_layer_id) REFERENCES public.layers(layer_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4936 (class 2606 OID 16651)
-- Name: gcps fk_gcps_student; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE public.gcps
    ADD CONSTRAINT fk_gcps_student FOREIGN KEY (student_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4947 (class 2606 OID 122890)
-- Name: super_admin_bootstrap_guard super_admin_bootstrap_guard_bootstrapped_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.super_admin_bootstrap_guard
    ADD CONSTRAINT super_admin_bootstrap_guard_bootstrapped_by_fkey FOREIGN KEY (bootstrapped_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- TOC entry 4948 (class 2606 OID 122895)
-- Name: super_admin_bootstrap_guard super_admin_bootstrap_guard_promoted_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: neondb_owner
--

ALTER TABLE ONLY public.super_admin_bootstrap_guard
    ADD CONSTRAINT super_admin_bootstrap_guard_promoted_user_id_fkey FOREIGN KEY (promoted_user_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- TOC entry 5106 (class 0 OID 0)
-- Dependencies: 6
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: pg_database_owner
--

GRANT USAGE ON SCHEMA public TO gcp_app_runtime;


--
-- TOC entry 5108 (class 0 OID 0)
-- Dependencies: 245
-- Name: TABLE admin_audit_log; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT ON TABLE public.admin_audit_log TO gcp_app_runtime;


--
-- TOC entry 5109 (class 0 OID 0)
-- Dependencies: 244
-- Name: SEQUENCE admin_audit_log_audit_id_seq; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,USAGE ON SEQUENCE public.admin_audit_log_audit_id_seq TO gcp_app_runtime;


--
-- TOC entry 5110 (class 0 OID 0)
-- Dependencies: 242
-- Name: TABLE app_settings; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.app_settings TO gcp_app_runtime;


--
-- TOC entry 5111 (class 0 OID 0)
-- Dependencies: 243
-- Name: TABLE auth_sessions; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.auth_sessions TO gcp_app_runtime;


--
-- TOC entry 5112 (class 0 OID 0)
-- Dependencies: 258
-- Name: TABLE coverage_feature_assignments; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.coverage_feature_assignments TO gcp_app_runtime;


--
-- TOC entry 5113 (class 0 OID 0)
-- Dependencies: 259
-- Name: TABLE coverage_feature_tasks; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.coverage_feature_tasks TO gcp_app_runtime;


--
-- TOC entry 5114 (class 0 OID 0)
-- Dependencies: 257
-- Name: TABLE coverage_features; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.coverage_features TO gcp_app_runtime;


--
-- TOC entry 5115 (class 0 OID 0)
-- Dependencies: 256
-- Name: SEQUENCE coverage_features_coverage_feature_id_seq; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,USAGE ON SEQUENCE public.coverage_features_coverage_feature_id_seq TO gcp_app_runtime;


--
-- TOC entry 5116 (class 0 OID 0)
-- Dependencies: 255
-- Name: TABLE coverage_layers; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.coverage_layers TO gcp_app_runtime;


--
-- TOC entry 5117 (class 0 OID 0)
-- Dependencies: 254
-- Name: SEQUENCE coverage_layers_coverage_layer_id_seq; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,USAGE ON SEQUENCE public.coverage_layers_coverage_layer_id_seq TO gcp_app_runtime;


--
-- TOC entry 5118 (class 0 OID 0)
-- Dependencies: 248
-- Name: TABLE gcp_context_categories; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.gcp_context_categories TO gcp_app_runtime;


--
-- TOC entry 5119 (class 0 OID 0)
-- Dependencies: 247
-- Name: SEQUENCE gcp_context_categories_context_category_id_seq; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,USAGE ON SEQUENCE public.gcp_context_categories_context_category_id_seq TO gcp_app_runtime;


--
-- TOC entry 5120 (class 0 OID 0)
-- Dependencies: 225
-- Name: TABLE gcps; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.gcps TO gcp_app_runtime;


--
-- TOC entry 5121 (class 0 OID 0)
-- Dependencies: 224
-- Name: SEQUENCE gcps_gcp_id_seq; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,USAGE ON SEQUENCE public.gcps_gcp_id_seq TO gcp_app_runtime;


--
-- TOC entry 5122 (class 0 OID 0)
-- Dependencies: 223
-- Name: TABLE layers; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.layers TO gcp_app_runtime;


--
-- TOC entry 5123 (class 0 OID 0)
-- Dependencies: 222
-- Name: SEQUENCE layers_layer_id_seq; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,USAGE ON SEQUENCE public.layers_layer_id_seq TO gcp_app_runtime;


--
-- TOC entry 5124 (class 0 OID 0)
-- Dependencies: 260
-- Name: TABLE super_admin_bootstrap_guard; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT ON TABLE public.super_admin_bootstrap_guard TO gcp_app_runtime;


--
-- TOC entry 5125 (class 0 OID 0)
-- Dependencies: 260 5124
-- Name: COLUMN super_admin_bootstrap_guard.bootstrap_completed_at; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT UPDATE(bootstrap_completed_at) ON TABLE public.super_admin_bootstrap_guard TO gcp_app_runtime;


--
-- TOC entry 5126 (class 0 OID 0)
-- Dependencies: 260 5124
-- Name: COLUMN super_admin_bootstrap_guard.bootstrapped_by; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT UPDATE(bootstrapped_by) ON TABLE public.super_admin_bootstrap_guard TO gcp_app_runtime;


--
-- TOC entry 5127 (class 0 OID 0)
-- Dependencies: 260 5124
-- Name: COLUMN super_admin_bootstrap_guard.promoted_user_id; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT UPDATE(promoted_user_id) ON TABLE public.super_admin_bootstrap_guard TO gcp_app_runtime;


--
-- TOC entry 5128 (class 0 OID 0)
-- Dependencies: 221
-- Name: TABLE users; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT ON TABLE public.users TO gcp_app_runtime;


--
-- TOC entry 5129 (class 0 OID 0)
-- Dependencies: 221 5128
-- Name: COLUMN users.username; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT INSERT(username),UPDATE(username) ON TABLE public.users TO gcp_app_runtime;


--
-- TOC entry 5130 (class 0 OID 0)
-- Dependencies: 221 5128
-- Name: COLUMN users.email; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT INSERT(email),UPDATE(email) ON TABLE public.users TO gcp_app_runtime;


--
-- TOC entry 5131 (class 0 OID 0)
-- Dependencies: 221 5128
-- Name: COLUMN users.password_hash; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT INSERT(password_hash),UPDATE(password_hash) ON TABLE public.users TO gcp_app_runtime;


--
-- TOC entry 5132 (class 0 OID 0)
-- Dependencies: 221 5128
-- Name: COLUMN users.user_role; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT UPDATE(user_role) ON TABLE public.users TO gcp_app_runtime;


--
-- TOC entry 5133 (class 0 OID 0)
-- Dependencies: 221 5128
-- Name: COLUMN users.is_active; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT UPDATE(is_active) ON TABLE public.users TO gcp_app_runtime;


--
-- TOC entry 5134 (class 0 OID 0)
-- Dependencies: 221 5128
-- Name: COLUMN users.must_change_password; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT INSERT(must_change_password),UPDATE(must_change_password) ON TABLE public.users TO gcp_app_runtime;


--
-- TOC entry 5135 (class 0 OID 0)
-- Dependencies: 220
-- Name: SEQUENCE users_user_id_seq; Type: ACL; Schema: public; Owner: neondb_owner
--

GRANT SELECT,USAGE ON SEQUENCE public.users_user_id_seq TO gcp_app_runtime;


--
-- TOC entry 3056 (class 826 OID 16565)
-- Name: DEFAULT PRIVILEGES FOR SEQUENCES; Type: DEFAULT ACL; Schema: public; Owner: cloud_admin
--

ALTER DEFAULT PRIVILEGES FOR ROLE cloud_admin IN SCHEMA public GRANT ALL ON SEQUENCES TO neon_superuser WITH GRANT OPTION;


--
-- TOC entry 3057 (class 826 OID 16564)
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: public; Owner: cloud_admin
--

ALTER DEFAULT PRIVILEGES FOR ROLE cloud_admin IN SCHEMA public GRANT ALL ON TABLES TO neon_superuser WITH GRANT OPTION;


-- Completed on 2026-12-04 11:21:18

--
-- PostgreSQL database dump complete
--

\unrestrict upYfFEIb021OFXwuu6Ka6dgZQ8O3XH4iHPfz4DaxnOqwOBvY7OPjKUq3USs23Ku


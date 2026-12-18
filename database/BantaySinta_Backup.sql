--
-- PostgreSQL database dump
--

\restrict 8QImqL8ouHLkGo991khJ4EBEXihtgyrLUSOzJAt71JBgBaSfokORgdtgoCnhLr7

-- Dumped from database version 18.7
-- Dumped by pg_dump version 18.7

-- Started on 2026-12-18 23:26:23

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
-- TOC entry 3 (class 3079 OID 19267)
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- TOC entry 5299 (class 0 OID 0)
-- Dependencies: 3
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


--
-- TOC entry 2 (class 3079 OID 19399)
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- TOC entry 5300 (class 0 OID 0)
-- Dependencies: 2
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- TOC entry 277 (class 1255 OID 19368)
-- Name: f_camera_id(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.f_camera_id(p_camera character varying) RETURNS integer
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE v_id INT;
BEGIN
    SELECT camera_id INTO v_id FROM camera_tbl WHERE name = btrim(p_camera);
    IF v_id IS NULL THEN
        RAISE EXCEPTION 'Unknown camera: %', p_camera;
    END IF;
    RETURN v_id;
END $$;


ALTER FUNCTION public.f_camera_id(p_camera character varying) OWNER TO postgres;

--
-- TOC entry 333 (class 1255 OID 19365)
-- Name: f_program_id(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.f_program_id(p_name character varying) RETURNS integer
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE v_id INT;
BEGIN
    SELECT program_id INTO v_id FROM program_tbl WHERE program_code = upper(btrim(p_name));
    IF v_id IS NULL THEN
        RAISE EXCEPTION 'Unknown program: %', p_name;
    END IF;
    RETURN v_id;
END $$;


ALTER FUNCTION public.f_program_id(p_name character varying) OWNER TO postgres;

--
-- TOC entry 335 (class 1255 OID 19367)
-- Name: f_role_id(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.f_role_id(p_name character varying) RETURNS integer
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE v_id INT;
BEGIN
    SELECT role_id INTO v_id FROM role_tbl WHERE role_name = btrim(p_name);
    IF v_id IS NULL THEN
        RAISE EXCEPTION 'Unknown role: %', p_name;
    END IF;
    RETURN v_id;
END $$;


ALTER FUNCTION public.f_role_id(p_name character varying) OWNER TO postgres;

--
-- TOC entry 265 (class 1255 OID 19366)
-- Name: f_status_id(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.f_status_id(p_name character varying) RETURNS integer
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE v_id INT;
BEGIN
    SELECT academic_status_id INTO v_id FROM academicstatus_tbl WHERE status_name = btrim(p_name);
    IF v_id IS NULL THEN
        RAISE EXCEPTION 'Unknown academic status: %', p_name;
    END IF;
    RETURN v_id;
END $$;


ALTER FUNCTION public.f_status_id(p_name character varying) OWNER TO postgres;

--
-- TOC entry 314 (class 1255 OID 19397)
-- Name: get_cameras(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_cameras() RETURNS TABLE(camera_id integer, name character varying, location character varying)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT c.camera_id, c.name, c.location FROM camera_tbl c
    WHERE c.is_active ORDER BY 1;
$$;


ALTER FUNCTION public.get_cameras() OWNER TO postgres;

--
-- TOC entry 249 (class 1255 OID 19437)
-- Name: get_entry_history(integer, timestamp with time zone, bigint); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_entry_history(p_limit integer DEFAULT 5, p_before_time timestamp with time zone DEFAULT NULL::timestamp with time zone, p_before_id bigint DEFAULT NULL::bigint) RETURNS TABLE(entry_id bigint, entry_datetime timestamp with time zone, student_id integer, student_no character varying, full_name text, academic_status character varying, authorization_status character varying, time_label text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT e.entry_id, e.entry_datetime, e.student_id, s.student_no,
           COALESCE(s.student_firstname || ' ' || s.student_lastname, 'Unknown'),
           g.academic_status,
           COALESCE(a.status_name, 'No decision'),
           to_char(e.entry_datetime AT TIME ZONE 'Asia/Manila', 'Mon DD, YYYY HH12:MI:SS AM')
    FROM (
        SELECT x.entry_id, x.entry_datetime, x.student_id, x.authorization_status_id
        FROM entry_tbl x
        WHERE (x.entry_datetime, x.entry_id) <
              (COALESCE(p_before_time, 'infinity'::timestamptz),
               COALESCE(p_before_id, 9223372036854775807))
        ORDER BY x.entry_datetime DESC, x.entry_id DESC
        LIMIT p_limit
    ) e
    LEFT JOIN student_tbl s ON s.student_id = e.student_id
    LEFT JOIN LATERAL get_student(e.student_id) g ON true
    LEFT JOIN authorizationstatus_tbl a
           ON a.authorization_status_id = e.authorization_status_id
    ORDER BY e.entry_datetime DESC, e.entry_id DESC;
$$;


ALTER FUNCTION public.get_entry_history(p_limit integer, p_before_time timestamp with time zone, p_before_id bigint) OWNER TO postgres;

--
-- TOC entry 353 (class 1255 OID 19395)
-- Name: get_face_encodings(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_face_encodings() RETURNS TABLE(student_id integer, embedding double precision[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT f.student_id, f.embedding FROM face_tbl f;
$$;


ALTER FUNCTION public.get_face_encodings() OWNER TO postgres;

--
-- TOC entry 350 (class 1255 OID 19438)
-- Name: get_front_photo(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_front_photo(p_student_id integer) RETURNS character varying
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT photo FROM face_tbl WHERE student_id = p_student_id AND angle = 'front' LIMIT 1;
$$;


ALTER FUNCTION public.get_front_photo(p_student_id integer) OWNER TO postgres;

--
-- TOC entry 336 (class 1255 OID 19393)
-- Name: get_login(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_login(p_username character varying) RETURNS TABLE(user_id integer, password_hash character varying, first_name character varying, role_name character varying)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT u.user_id, u.password_hash, u.first_name, r.role_name
    FROM user_tbl u JOIN role_tbl r USING (role_id)
    WHERE u.username = btrim(p_username) AND u.is_active;
$$;


ALTER FUNCTION public.get_login(p_username character varying) OWNER TO postgres;

--
-- TOC entry 322 (class 1255 OID 19396)
-- Name: get_programs(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_programs() RETURNS TABLE(program_code character varying, program_name character varying)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT p.program_code, p.program_name FROM program_tbl p ORDER BY 1;
$$;


ALTER FUNCTION public.get_programs() OWNER TO postgres;

--
-- TOC entry 284 (class 1255 OID 19255)
-- Name: get_student(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_student(p_student_id integer) RETURNS TABLE(student_id integer, student_no character varying, student_firstname character varying, student_lastname character varying, program_code character varying, program_name character varying, year_level integer, academic_status character varying)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT s.student_id, s.student_no, s.student_firstname, s.student_lastname,
           p.program_code, p.program_name,
           EXTRACT(YEAR FROM CURRENT_DATE - INTERVAL '7 months')::int
             - EXTRACT(YEAR FROM first_enr.d - INTERVAL '7 months')::int
             + 1 + s.year_adjustment,
           last_enr.status_name
    FROM student_tbl s
    JOIN program_tbl p ON p.program_id = s.program_id
    LEFT JOIN LATERAL (
        SELECT MIN(e.enrollment_date) AS d
        FROM enrollment_tbl e WHERE e.student_id = s.student_id
    ) first_enr ON true
    LEFT JOIN LATERAL (
        SELECT a.status_name
        FROM enrollment_tbl e
        JOIN academicstatus_tbl a ON a.academic_status_id = e.academic_status_id
        WHERE e.student_id = s.student_id
        ORDER BY e.enrollment_date DESC LIMIT 1
    ) last_enr ON true
    WHERE s.student_id = p_student_id;
$$;


ALTER FUNCTION public.get_student(p_student_id integer) OWNER TO postgres;

--
-- TOC entry 365 (class 1255 OID 19359)
-- Name: get_student_by_no(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_student_by_no(p_student_no character varying) RETURNS TABLE(student_id integer, student_no character varying, student_firstname character varying, student_lastname character varying, program_code character varying, program_name character varying, year_level integer, academic_status character varying, allowed boolean)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT g.*, is_student_allowed(g.student_id)
    FROM student_tbl s
    CROSS JOIN LATERAL get_student(s.student_id) g
    WHERE s.student_no = upper(btrim(p_student_no));
$$;


ALTER FUNCTION public.get_student_by_no(p_student_no character varying) OWNER TO postgres;

--
-- TOC entry 251 (class 1255 OID 19439)
-- Name: get_unknown_snapshot(bigint); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_unknown_snapshot(p_entry_id bigint) RETURNS character varying
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT snapshot FROM entry_tbl WHERE entry_id = p_entry_id AND student_id IS NULL;
$$;


ALTER FUNCTION public.get_unknown_snapshot(p_entry_id bigint) OWNER TO postgres;

--
-- TOC entry 338 (class 1255 OID 19394)
-- Name: get_users(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_users() RETURNS TABLE(user_id integer, username character varying, first_name character varying, last_name character varying, role_name character varying, is_active boolean)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT u.user_id, u.username, u.first_name, u.last_name, r.role_name, u.is_active
    FROM user_tbl u JOIN role_tbl r USING (role_id)
    ORDER BY u.username;
$$;


ALTER FUNCTION public.get_users() OWNER TO postgres;

--
-- TOC entry 294 (class 1255 OID 19256)
-- Name: is_student_allowed(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.is_student_allowed(p_student_id integer) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT COALESCE(
        (SELECT academic_status = 'Enrolled' FROM get_student(p_student_id)), false);
$$;


ALTER FUNCTION public.is_student_allowed(p_student_id integer) OWNER TO postgres;

--
-- TOC entry 298 (class 1255 OID 19363)
-- Name: report_by_program(date, date); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.report_by_program(p_from date, p_to date) RETURNS TABLE(program_code character varying, total_entries bigint, unique_students bigint)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT p.program_code, COUNT(e.entry_id), COUNT(DISTINCT e.student_id)
    FROM program_tbl p
    LEFT JOIN student_tbl s ON s.program_id = p.program_id
    LEFT JOIN entry_tbl e ON e.student_id = s.student_id
         AND e.entry_datetime >= p_from AND e.entry_datetime < p_to + 1
    GROUP BY p.program_code
    ORDER BY 2 DESC, 1;
$$;


ALTER FUNCTION public.report_by_program(p_from date, p_to date) OWNER TO postgres;

--
-- TOC entry 259 (class 1255 OID 19362)
-- Name: report_daily(date, date); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.report_daily(p_from date, p_to date) RETURNS TABLE(report_date date, total bigint, authorized bigint, denied bigint, unknown bigint, denied_percent numeric)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT e.entry_datetime::date,
           COUNT(*),
           COUNT(*) FILTER (WHERE a.status_name = 'Authorized'),
           COUNT(*) FILTER (WHERE a.status_name = 'Denied'),
           COUNT(*) FILTER (WHERE e.authorization_status_id IS NULL),
           ROUND(100.0 * COUNT(*) FILTER (WHERE a.status_name = 'Denied') / NULLIF(COUNT(*), 0), 2)
    FROM entry_tbl e
    LEFT JOIN authorizationstatus_tbl a USING (authorization_status_id)
    WHERE e.entry_datetime >= p_from AND e.entry_datetime < p_to + 1
    GROUP BY 1
    ORDER BY 1;
$$;


ALTER FUNCTION public.report_daily(p_from date, p_to date) OWNER TO postgres;

--
-- TOC entry 308 (class 1255 OID 19364)
-- Name: report_peak_hours(date, date); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.report_peak_hours(p_from date, p_to date) RETURNS TABLE(hour_of_day integer, total_entries bigint)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
    SELECT EXTRACT(HOUR FROM entry_datetime)::int, COUNT(*)
    FROM entry_tbl
    WHERE entry_datetime >= p_from AND entry_datetime < p_to + 1
    GROUP BY 1
    ORDER BY 1;
$$;


ALTER FUNCTION public.report_peak_hours(p_from date, p_to date) OWNER TO postgres;

--
-- TOC entry 329 (class 1255 OID 19361)
-- Name: search_entries(date, date, character varying, character varying, character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.search_entries(p_from date DEFAULT CURRENT_DATE, p_to date DEFAULT CURRENT_DATE, p_authorization character varying DEFAULT NULL::character varying, p_verification character varying DEFAULT NULL::character varying, p_program character varying DEFAULT NULL::character varying, p_limit integer DEFAULT 100, p_offset integer DEFAULT 0) RETURNS TABLE(entry_id bigint, entry_datetime timestamp with time zone, student_no character varying, full_name text, program_code character varying, verification character varying, authorization_status character varying, camera character varying, snapshot character varying)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
#variable_conflict use_column
BEGIN
    RETURN QUERY
    SELECT e.entry_id, e.entry_datetime, s.student_no,
           COALESCE(s.student_lastname || ', ' || s.student_firstname, 'Unknown'),
           p.program_code, v.result_name, a.status_name, c.name, e.snapshot
    FROM entry_tbl e
    JOIN verificationresult_tbl v USING (verification_result_id)
    LEFT JOIN authorizationstatus_tbl a USING (authorization_status_id)
    LEFT JOIN student_tbl s ON s.student_id = e.student_id
    LEFT JOIN program_tbl p ON p.program_id = s.program_id
    LEFT JOIN camera_tbl c ON c.camera_id = e.camera_id
    WHERE e.entry_datetime >= p_from AND e.entry_datetime < p_to + 1
      AND (p_authorization IS NULL OR a.status_name  = p_authorization)
      AND (p_verification  IS NULL OR v.result_name  = p_verification)
      AND (p_program       IS NULL OR p.program_code = p_program)
    ORDER BY e.entry_datetime DESC, e.entry_id DESC
    LIMIT p_limit OFFSET p_offset;
END $$;


ALTER FUNCTION public.search_entries(p_from date, p_to date, p_authorization character varying, p_verification character varying, p_program character varying, p_limit integer, p_offset integer) OWNER TO postgres;

--
-- TOC entry 283 (class 1255 OID 19360)
-- Name: search_students(text, character varying, integer, character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.search_students(p_search text DEFAULT NULL::text, p_program character varying DEFAULT NULL::character varying, p_year_level integer DEFAULT NULL::integer, p_status character varying DEFAULT NULL::character varying, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0) RETURNS TABLE(student_id integer, student_no character varying, full_name text, program_code character varying, year_level integer, academic_status character varying)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
#variable_conflict use_column
BEGIN
    RETURN QUERY
    SELECT g.student_id, g.student_no,
           g.student_lastname || ', ' || g.student_firstname,
           g.program_code, g.year_level, g.academic_status
    FROM (
        -- find and sort students first, so get_student runs on as few as possible
        SELECT st.student_id, st.student_lastname, st.student_firstname
        FROM student_tbl st
        JOIN program_tbl pr ON pr.program_id = st.program_id
        WHERE (NULLIF(btrim(p_search), '') IS NULL
               OR st.student_no = upper(btrim(p_search))
               OR (st.student_firstname || ' ' || st.student_lastname)
                  ILIKE '%' || btrim(p_search) || '%')
          AND (p_program IS NULL OR pr.program_code = p_program)
        ORDER BY st.student_lastname, st.student_firstname, st.student_id
        -- year/status are computed, so the page can only be cut here without them
        LIMIT CASE WHEN p_year_level IS NULL AND p_status IS NULL
                   THEN p_limit + p_offset END
    ) s
    CROSS JOIN LATERAL get_student(s.student_id) g
    WHERE (p_year_level IS NULL OR g.year_level      = p_year_level)
      AND (p_status     IS NULL OR g.academic_status = p_status)
    ORDER BY s.student_lastname, s.student_firstname, s.student_id
    LIMIT p_limit OFFSET p_offset;
END $$;


ALTER FUNCTION public.search_students(p_search text, p_program character varying, p_year_level integer, p_status character varying, p_limit integer, p_offset integer) OWNER TO postgres;

--
-- TOC entry 334 (class 1255 OID 19369)
-- Name: sp_add_enrollment(integer, date, character varying, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_add_enrollment(IN p_student_id integer, IN p_enrollment_date date, IN p_status character varying DEFAULT 'Enrolled'::character varying, INOUT p_enrollment_id integer DEFAULT NULL::integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE v_start INT;
BEGIN
    IF p_enrollment_date IS NULL THEN
        RAISE EXCEPTION 'Enrollment date is required';
    END IF;
    PERFORM 1 FROM student_tbl WHERE student_id = p_student_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Student % not found', p_student_id; END IF;
    IF EXISTS (SELECT 1 FROM enrollment_tbl
               WHERE student_id = p_student_id AND enrollment_date = p_enrollment_date) THEN
        RAISE EXCEPTION 'Student already has an enrollment on %', p_enrollment_date;
    END IF;

    v_start := EXTRACT(YEAR FROM p_enrollment_date - INTERVAL '7 months');
    INSERT INTO enrollment_tbl (student_id, enrollment_date, school_year, academic_status_id)
    VALUES (p_student_id, p_enrollment_date, v_start || '-' || (v_start + 1),
            f_status_id(p_status))
    RETURNING enrollment_id INTO p_enrollment_id;
END $$;


ALTER PROCEDURE public.sp_add_enrollment(IN p_student_id integer, IN p_enrollment_date date, IN p_status character varying, INOUT p_enrollment_id integer) OWNER TO postgres;

--
-- TOC entry 248 (class 1255 OID 19375)
-- Name: sp_add_face(integer, double precision[], character varying, character varying, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_add_face(IN p_student_id integer, IN p_embedding double precision[], IN p_angle character varying, IN p_photo character varying DEFAULT NULL::character varying, INOUT p_face_id integer DEFAULT NULL::integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF p_embedding IS NULL OR COALESCE(array_length(p_embedding, 1), 0) <> 128 THEN
        RAISE EXCEPTION 'Face embedding must be an array of exactly 128 floats';
    END IF;
    IF p_angle IS NULL OR p_angle NOT IN ('front', 'left', 'right') THEN
        RAISE EXCEPTION 'Angle must be front, left or right';
    END IF;

    INSERT INTO face_tbl (student_id, embedding, angle, photo)
    VALUES (p_student_id, p_embedding, p_angle, p_photo)
    RETURNING face_id INTO p_face_id;
EXCEPTION WHEN foreign_key_violation THEN
    RAISE EXCEPTION 'Student % not found', p_student_id;
END $$;


ALTER PROCEDURE public.sp_add_face(IN p_student_id integer, IN p_embedding double precision[], IN p_angle character varying, IN p_photo character varying, INOUT p_face_id integer) OWNER TO postgres;

--
-- TOC entry 301 (class 1255 OID 19381)
-- Name: sp_add_program(character varying, character varying, smallint, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_add_program(IN p_code character varying, IN p_name character varying, IN p_years smallint DEFAULT 4, INOUT p_program_id integer DEFAULT NULL::integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF COALESCE(btrim(p_code), '') = '' OR COALESCE(btrim(p_name), '') = '' THEN
        RAISE EXCEPTION 'Program code and name are required';
    END IF;
    IF p_years IS NULL OR p_years NOT BETWEEN 1 AND 8 THEN
        RAISE EXCEPTION 'Program years must be 1 to 8';
    END IF;
    INSERT INTO program_tbl (program_code, program_name, program_years)
    VALUES (upper(btrim(p_code)), btrim(p_name), p_years)
    RETURNING program_id INTO p_program_id;
EXCEPTION WHEN unique_violation THEN
    RAISE EXCEPTION 'Program % already exists', p_code;
END $$;


ALTER PROCEDURE public.sp_add_program(IN p_code character varying, IN p_name character varying, IN p_years smallint, INOUT p_program_id integer) OWNER TO postgres;

--
-- TOC entry 300 (class 1255 OID 19378)
-- Name: sp_add_user(character varying, character varying, character varying, character varying, character varying, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_add_user(IN p_username character varying, IN p_password_hash character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_role character varying, INOUT p_user_id integer DEFAULT NULL::integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF COALESCE(btrim(p_username), '') = '' OR COALESCE(p_password_hash, '') = ''
       OR COALESCE(btrim(p_firstname), '') = '' OR COALESCE(btrim(p_lastname), '') = '' THEN
        RAISE EXCEPTION 'Username, password and names are required';
    END IF;
    INSERT INTO user_tbl (username, password_hash, first_name, last_name, role_id)
    VALUES (btrim(p_username), p_password_hash, btrim(p_firstname), btrim(p_lastname),
            f_role_id(p_role))
    RETURNING user_id INTO p_user_id;
EXCEPTION WHEN unique_violation THEN
    RAISE EXCEPTION 'Username % is already taken', p_username;
END $$;


ALTER PROCEDURE public.sp_add_user(IN p_username character varying, IN p_password_hash character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_role character varying, INOUT p_user_id integer) OWNER TO postgres;

--
-- TOC entry 348 (class 1255 OID 19371)
-- Name: sp_delete_enrollment(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_delete_enrollment(IN p_enrollment_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    DELETE FROM enrollment_tbl WHERE enrollment_id = p_enrollment_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Enrollment % not found', p_enrollment_id; END IF;
END $$;


ALTER PROCEDURE public.sp_delete_enrollment(IN p_enrollment_id integer) OWNER TO postgres;

--
-- TOC entry 295 (class 1255 OID 19377)
-- Name: sp_delete_face(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_delete_face(IN p_face_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    DELETE FROM face_tbl WHERE face_id = p_face_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Face record % not found', p_face_id; END IF;
END $$;


ALTER PROCEDURE public.sp_delete_face(IN p_face_id integer) OWNER TO postgres;

--
-- TOC entry 275 (class 1255 OID 19383)
-- Name: sp_delete_program(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_delete_program(IN p_program_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    DELETE FROM program_tbl WHERE program_id = p_program_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Program % not found', p_program_id; END IF;
EXCEPTION WHEN foreign_key_violation THEN
    RAISE EXCEPTION 'Program still has students';
END $$;


ALTER PROCEDURE public.sp_delete_program(IN p_program_id integer) OWNER TO postgres;

--
-- TOC entry 364 (class 1255 OID 19374)
-- Name: sp_delete_student(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_delete_student(IN p_student_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    PERFORM 1 FROM student_tbl WHERE student_id = p_student_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Student % not found', p_student_id; END IF;
    IF EXISTS (SELECT 1 FROM entry_tbl WHERE student_id = p_student_id) THEN
        RAISE EXCEPTION 'Student has entry records. Set the status to Dropped instead';
    END IF;
    DELETE FROM student_tbl WHERE student_id = p_student_id;
END $$;


ALTER PROCEDURE public.sp_delete_student(IN p_student_id integer) OWNER TO postgres;

--
-- TOC entry 342 (class 1255 OID 19380)
-- Name: sp_delete_user(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_delete_user(IN p_user_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    PERFORM 1 FROM user_tbl WHERE user_id = p_user_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'User % not found', p_user_id; END IF;
    IF EXISTS (SELECT 1 FROM entry_tbl WHERE user_id = p_user_id) THEN
        RAISE EXCEPTION 'User has entry records. Deactivate the account instead';
    END IF;
    DELETE FROM user_tbl WHERE user_id = p_user_id;
END $$;


ALTER PROCEDURE public.sp_delete_user(IN p_user_id integer) OWNER TO postgres;

--
-- TOC entry 323 (class 1255 OID 19384)
-- Name: sp_log_entry(integer, real, character varying, character varying, integer, bigint, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_log_entry(IN p_student_id integer, IN p_confidence real DEFAULT NULL::real, IN p_snapshot character varying DEFAULT NULL::character varying, IN p_camera character varying DEFAULT NULL::character varying, IN p_user_id integer DEFAULT NULL::integer, INOUT p_entry_id bigint DEFAULT NULL::bigint, INOUT p_authorization character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_auth      INT;
    v_camera_id INT;
BEGIN
    IF p_user_id IS NOT NULL AND NOT EXISTS
       (SELECT 1 FROM user_tbl WHERE user_id = p_user_id AND is_active) THEN
        RAISE EXCEPTION 'User % is not an active account', p_user_id;
    END IF;

    IF p_camera IS NOT NULL THEN
        v_camera_id := f_camera_id(p_camera);
    END IF;

    INSERT INTO entry_tbl (student_id, confidence, snapshot, camera_id, user_id)
    VALUES (p_student_id, p_confidence, p_snapshot, v_camera_id, p_user_id)
    RETURNING entry_id, authorization_status_id INTO p_entry_id, v_auth;

    IF p_entry_id IS NULL THEN
        p_authorization := NULL; -- Ignored duplicate scan within 30s
    ELSE
        SELECT status_name INTO p_authorization
        FROM authorizationstatus_tbl WHERE authorization_status_id = v_auth;
    END IF;
EXCEPTION WHEN foreign_key_violation THEN
    RAISE EXCEPTION 'Student % not found', p_student_id;
END $$;


ALTER PROCEDURE public.sp_log_entry(IN p_student_id integer, IN p_confidence real, IN p_snapshot character varying, IN p_camera character varying, IN p_user_id integer, INOUT p_entry_id bigint, INOUT p_authorization character varying) OWNER TO postgres;

--
-- TOC entry 344 (class 1255 OID 19372)
-- Name: sp_register_student(character varying, character varying, character varying, character varying, date, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_register_student(IN p_student_no character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_program_code character varying, IN p_enrollment_date date DEFAULT CURRENT_DATE, INOUT p_student_id integer DEFAULT NULL::integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE v_enrollment_id INT;
BEGIN
    IF COALESCE(btrim(p_student_no), '') = '' OR COALESCE(btrim(p_firstname), '') = ''
       OR COALESCE(btrim(p_lastname), '') = '' THEN
        RAISE EXCEPTION 'Student number, first name and last name are required';
    END IF;

    INSERT INTO student_tbl (student_no, student_firstname, student_lastname, program_id)
    VALUES (p_student_no, p_firstname, p_lastname, f_program_id(p_program_code))
    RETURNING student_id INTO p_student_id;

    CALL sp_add_enrollment(p_student_id, p_enrollment_date, 'Enrolled', v_enrollment_id);
EXCEPTION WHEN unique_violation THEN
    RAISE EXCEPTION 'Student number % already exists', p_student_no;
END $$;


ALTER PROCEDURE public.sp_register_student(IN p_student_no character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_program_code character varying, IN p_enrollment_date date, INOUT p_student_id integer) OWNER TO postgres;

--
-- TOC entry 358 (class 1255 OID 19370)
-- Name: sp_update_enrollment(integer, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_update_enrollment(IN p_enrollment_id integer, IN p_status character varying)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    UPDATE enrollment_tbl SET academic_status_id = f_status_id(p_status)
    WHERE enrollment_id = p_enrollment_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Enrollment % not found', p_enrollment_id; END IF;
END $$;


ALTER PROCEDURE public.sp_update_enrollment(IN p_enrollment_id integer, IN p_status character varying) OWNER TO postgres;

--
-- TOC entry 270 (class 1255 OID 19376)
-- Name: sp_update_face(integer, double precision[], character varying, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_update_face(IN p_face_id integer, IN p_embedding double precision[] DEFAULT NULL::double precision[], IN p_angle character varying DEFAULT NULL::character varying, IN p_photo character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF p_embedding IS NOT NULL AND COALESCE(array_length(p_embedding, 1), 0) <> 128 THEN
        RAISE EXCEPTION 'Face embedding must be an array of exactly 128 floats';
    END IF;
    IF p_angle IS NOT NULL AND p_angle NOT IN ('front', 'left', 'right') THEN
        RAISE EXCEPTION 'Angle must be front, left or right';
    END IF;

    UPDATE face_tbl SET
        embedding  = COALESCE(p_embedding, embedding),
        angle      = COALESCE(p_angle, angle),
        photo      = COALESCE(p_photo, photo),
        created_at = now()
    WHERE face_id = p_face_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Face record % not found', p_face_id; END IF;
END $$;


ALTER PROCEDURE public.sp_update_face(IN p_face_id integer, IN p_embedding double precision[], IN p_angle character varying, IN p_photo character varying) OWNER TO postgres;

--
-- TOC entry 341 (class 1255 OID 19382)
-- Name: sp_update_program(integer, character varying, smallint); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_update_program(IN p_program_id integer, IN p_name character varying DEFAULT NULL::character varying, IN p_years smallint DEFAULT NULL::smallint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF (p_name IS NOT NULL AND btrim(p_name) = '')
       OR (p_years IS NOT NULL AND p_years NOT BETWEEN 1 AND 8) THEN
        RAISE EXCEPTION 'Name cannot be blank and years must be 1 to 8';
    END IF;

    UPDATE program_tbl SET
        program_name  = COALESCE(btrim(p_name), program_name),
        program_years = COALESCE(p_years, program_years)
    WHERE program_id = p_program_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Program % not found', p_program_id; END IF;
END $$;


ALTER PROCEDURE public.sp_update_program(IN p_program_id integer, IN p_name character varying, IN p_years smallint) OWNER TO postgres;

--
-- TOC entry 317 (class 1255 OID 19373)
-- Name: sp_update_student(integer, character varying, character varying, character varying, character varying, smallint); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_update_student(IN p_student_id integer, IN p_student_no character varying DEFAULT NULL::character varying, IN p_firstname character varying DEFAULT NULL::character varying, IN p_lastname character varying DEFAULT NULL::character varying, IN p_program_code character varying DEFAULT NULL::character varying, IN p_year_adjustment smallint DEFAULT NULL::smallint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF (p_student_no IS NOT NULL AND btrim(p_student_no) = '')
       OR (p_firstname IS NOT NULL AND btrim(p_firstname) = '')
       OR (p_lastname  IS NOT NULL AND btrim(p_lastname) = '') THEN
        RAISE EXCEPTION 'Student number and names cannot be blank';
    END IF;

    UPDATE student_tbl SET
        student_no        = COALESCE(p_student_no, student_no),
        student_firstname = COALESCE(p_firstname, student_firstname),
        student_lastname  = COALESCE(p_lastname, student_lastname),
        program_id        = CASE WHEN p_program_code IS NULL THEN program_id
                                 ELSE f_program_id(p_program_code) END,
        year_adjustment   = COALESCE(p_year_adjustment, year_adjustment)
    WHERE student_id = p_student_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Student % not found', p_student_id; END IF;
EXCEPTION WHEN unique_violation THEN
    RAISE EXCEPTION 'Student number % already exists', p_student_no;
END $$;


ALTER PROCEDURE public.sp_update_student(IN p_student_id integer, IN p_student_no character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_program_code character varying, IN p_year_adjustment smallint) OWNER TO postgres;

--
-- TOC entry 278 (class 1255 OID 19379)
-- Name: sp_update_user(integer, character varying, character varying, character varying, character varying, boolean); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_update_user(IN p_user_id integer, IN p_firstname character varying DEFAULT NULL::character varying, IN p_lastname character varying DEFAULT NULL::character varying, IN p_role character varying DEFAULT NULL::character varying, IN p_password_hash character varying DEFAULT NULL::character varying, IN p_is_active boolean DEFAULT NULL::boolean)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF (p_firstname IS NOT NULL AND btrim(p_firstname) = '')
       OR (p_lastname IS NOT NULL AND btrim(p_lastname) = '')
       OR (p_password_hash IS NOT NULL AND p_password_hash = '') THEN
        RAISE EXCEPTION 'Names and password cannot be blank';
    END IF;

    UPDATE user_tbl SET
        first_name    = COALESCE(btrim(p_firstname), first_name),
        last_name     = COALESCE(btrim(p_lastname), last_name),
        role_id       = CASE WHEN p_role IS NULL THEN role_id ELSE f_role_id(p_role) END,
        password_hash = COALESCE(p_password_hash, password_hash),
        is_active     = COALESCE(p_is_active, is_active)
    WHERE user_id = p_user_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'User % not found', p_user_id; END IF;
END $$;


ALTER PROCEDURE public.sp_update_user(IN p_user_id integer, IN p_firstname character varying, IN p_lastname character varying, IN p_role character varying, IN p_password_hash character varying, IN p_is_active boolean) OWNER TO postgres;

--
-- TOC entry 359 (class 1255 OID 19385)
-- Name: trg_entry_before_insert(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_entry_before_insert() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    -- automatic scans only; a guard's manual entry is always recorded
    IF NEW.student_id IS NOT NULL AND NEW.user_id IS NULL THEN
        -- lock the student so two cameras cannot both pass the check
        PERFORM 1 FROM student_tbl
         WHERE student_id = NEW.student_id FOR NO KEY UPDATE;

        IF EXISTS (SELECT 1 FROM entry_tbl
                   WHERE student_id = NEW.student_id
                     AND camera_id IS NOT DISTINCT FROM NEW.camera_id
                     AND entry_datetime > NEW.entry_datetime - INTERVAL '30 seconds'
                     AND entry_datetime < NEW.entry_datetime + INTERVAL '30 seconds') THEN
            RETURN NULL;          -- skip the insert
        END IF;
    END IF;

    IF NEW.verification_result_id IS NULL THEN
        SELECT verification_result_id INTO NEW.verification_result_id
        FROM verificationresult_tbl
        WHERE result_name = CASE WHEN NEW.student_id IS NULL
                                 THEN 'Not Verified' ELSE 'Verified' END;
    END IF;

    -- keep a value the guard chose; otherwise decide here
    IF NEW.user_id IS NULL OR NEW.authorization_status_id IS NULL THEN
        IF NEW.student_id IS NULL THEN
            NEW.authorization_status_id := NULL;   -- unknown person
        ELSE
            SELECT authorization_status_id INTO NEW.authorization_status_id
            FROM authorizationstatus_tbl
            WHERE status_name = CASE
                WHEN is_student_allowed(NEW.student_id)
                 AND EXISTS (SELECT 1 FROM verificationresult_tbl
                             WHERE verification_result_id = NEW.verification_result_id
                               AND result_name = 'Verified')
                THEN 'Authorized' ELSE 'Denied' END;
        END IF;
    END IF;
    RETURN NEW;
END $$;


ALTER FUNCTION public.trg_entry_before_insert() OWNER TO postgres;

--
-- TOC entry 260 (class 1255 OID 19387)
-- Name: trg_entry_protect(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_entry_protect() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF TG_OP = 'UPDATE'
       AND (to_jsonb(NEW) - 'student_id' - 'user_id')
         = (to_jsonb(OLD) - 'student_id' - 'user_id')
       AND (NEW.student_id IS NULL OR NEW.student_id = OLD.student_id)
       AND (NEW.user_id    IS NULL OR NEW.user_id    = OLD.user_id) THEN
        RETURN NEW;
    END IF;
    RAISE EXCEPTION 'entry_tbl records cannot be edited or deleted';
END $$;


ALTER FUNCTION public.trg_entry_protect() OWNER TO postgres;

--
-- TOC entry 254 (class 1255 OID 19391)
-- Name: trg_keep_one_admin(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_keep_one_admin() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM user_tbl u JOIN role_tbl r USING (role_id)
                   WHERE r.role_name = 'Admin' AND u.is_active) THEN
        RAISE EXCEPTION 'At least one active Admin account is required';
    END IF;
    RETURN NULL;
END $$;


ALTER FUNCTION public.trg_keep_one_admin() OWNER TO postgres;

--
-- TOC entry 310 (class 1255 OID 19440)
-- Name: trg_prevent_duplicate_face_angle(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_prevent_duplicate_face_angle() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Lock the student row to avoid concurrent duplicate registrations.
    PERFORM 1
    FROM student_tbl
    WHERE student_id = NEW.student_id
    FOR UPDATE;

    IF EXISTS (
        SELECT 1
        FROM face_tbl
        WHERE student_id = NEW.student_id
          AND angle = NEW.angle
          AND face_id IS DISTINCT FROM NEW.face_id
    ) THEN
        RAISE EXCEPTION
            'Student % already has a face record for angle: %',
            NEW.student_id, NEW.angle;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION public.trg_prevent_duplicate_face_angle() OWNER TO postgres;

--
-- TOC entry 352 (class 1255 OID 19389)
-- Name: trg_student_clean(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_student_clean() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    NEW.student_no        := upper(btrim(NEW.student_no));
    NEW.student_firstname := btrim(NEW.student_firstname);
    NEW.student_lastname  := btrim(NEW.student_lastname);
    RETURN NEW;
END $$;


ALTER FUNCTION public.trg_student_clean() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 224 (class 1259 OID 19080)
-- Name: academicstatus_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.academicstatus_tbl (
    academic_status_id integer NOT NULL,
    status_name character varying(30) NOT NULL
);


ALTER TABLE public.academicstatus_tbl OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 19079)
-- Name: academicstatus_tbl_academic_status_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.academicstatus_tbl ALTER COLUMN academic_status_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.academicstatus_tbl_academic_status_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 228 (class 1259 OID 19100)
-- Name: authorizationstatus_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.authorizationstatus_tbl (
    authorization_status_id integer NOT NULL,
    status_name character varying(30) NOT NULL
);


ALTER TABLE public.authorizationstatus_tbl OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 19099)
-- Name: authorizationstatus_tbl_authorization_status_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.authorizationstatus_tbl ALTER COLUMN authorization_status_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.authorizationstatus_tbl_authorization_status_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 232 (class 1259 OID 19120)
-- Name: camera_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.camera_tbl (
    camera_id integer NOT NULL,
    name character varying(50) NOT NULL,
    location character varying(100),
    is_active boolean DEFAULT true NOT NULL
);


ALTER TABLE public.camera_tbl OWNER TO postgres;

--
-- TOC entry 231 (class 1259 OID 19119)
-- Name: camera_tbl_camera_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.camera_tbl ALTER COLUMN camera_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.camera_tbl_camera_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 236 (class 1259 OID 19152)
-- Name: enrollment_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.enrollment_tbl (
    enrollment_id integer NOT NULL,
    student_id integer NOT NULL,
    enrollment_date date NOT NULL,
    school_year character varying(9) NOT NULL,
    academic_status_id integer NOT NULL,
    CONSTRAINT enrollment_tbl_school_year_check CHECK (((school_year)::text ~ '^\d{4}-\d{4}$'::text))
);


ALTER TABLE public.enrollment_tbl OWNER TO postgres;

--
-- TOC entry 235 (class 1259 OID 19151)
-- Name: enrollment_tbl_enrollment_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.enrollment_tbl ALTER COLUMN enrollment_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.enrollment_tbl_enrollment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 242 (class 1259 OID 19219)
-- Name: entry_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.entry_tbl (
    entry_id bigint NOT NULL,
    student_id integer,
    entry_datetime timestamp with time zone DEFAULT now() NOT NULL,
    verification_result_id integer NOT NULL,
    authorization_status_id integer,
    user_id integer,
    camera_id integer,
    confidence real,
    snapshot character varying(100)
);


ALTER TABLE public.entry_tbl OWNER TO postgres;

--
-- TOC entry 241 (class 1259 OID 19218)
-- Name: entry_tbl_entry_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.entry_tbl ALTER COLUMN entry_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.entry_tbl_entry_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 238 (class 1259 OID 19175)
-- Name: face_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.face_tbl (
    face_id integer NOT NULL,
    student_id integer NOT NULL,
    embedding double precision[] NOT NULL,
    angle character varying(10),
    photo character varying(100),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT face_tbl_angle_check CHECK (((angle)::text = ANY ((ARRAY['front'::character varying, 'left'::character varying, 'right'::character varying])::text[]))),
    CONSTRAINT face_tbl_embedding_check CHECK ((array_length(embedding, 1) = 128))
);


ALTER TABLE public.face_tbl OWNER TO postgres;

--
-- TOC entry 237 (class 1259 OID 19174)
-- Name: face_tbl_face_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.face_tbl ALTER COLUMN face_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.face_tbl_face_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 222 (class 1259 OID 19067)
-- Name: program_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.program_tbl (
    program_id integer NOT NULL,
    program_code character varying(20) NOT NULL,
    program_name character varying(100) NOT NULL,
    program_years smallint DEFAULT 4 NOT NULL
);


ALTER TABLE public.program_tbl OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 19066)
-- Name: program_tbl_program_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.program_tbl ALTER COLUMN program_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.program_tbl_program_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 230 (class 1259 OID 19110)
-- Name: role_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.role_tbl (
    role_id integer NOT NULL,
    role_name character varying(30) NOT NULL
);


ALTER TABLE public.role_tbl OWNER TO postgres;

--
-- TOC entry 229 (class 1259 OID 19109)
-- Name: role_tbl_role_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.role_tbl ALTER COLUMN role_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.role_tbl_role_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 234 (class 1259 OID 19132)
-- Name: student_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.student_tbl (
    student_id integer NOT NULL,
    student_no character varying(20) NOT NULL,
    student_firstname character varying(50) NOT NULL,
    student_lastname character varying(50) NOT NULL,
    program_id integer NOT NULL,
    year_adjustment smallint DEFAULT 0 NOT NULL
);


ALTER TABLE public.student_tbl OWNER TO postgres;

--
-- TOC entry 243 (class 1259 OID 19257)
-- Name: student_current; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.student_current AS
 SELECT s.student_id,
    s.student_no,
    s.student_firstname,
    s.student_lastname,
    s.program_id,
    s.year_adjustment,
    g.year_level,
    g.academic_status
   FROM (public.student_tbl s
     CROSS JOIN LATERAL public.get_student(s.student_id) g(student_id, student_no, student_firstname, student_lastname, program_code, program_name, year_level, academic_status));


ALTER VIEW public.student_current OWNER TO postgres;

--
-- TOC entry 233 (class 1259 OID 19131)
-- Name: student_tbl_student_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.student_tbl ALTER COLUMN student_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.student_tbl_student_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 245 (class 1259 OID 19443)
-- Name: students; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.students (
    student_id integer NOT NULL,
    student_no character varying(20) NOT NULL,
    first_name character varying(100) NOT NULL,
    last_name character varying(100) NOT NULL,
    program character varying(100),
    date_created timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.students OWNER TO postgres;

--
-- TOC entry 244 (class 1259 OID 19442)
-- Name: students_student_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.students_student_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.students_student_id_seq OWNER TO postgres;

--
-- TOC entry 5411 (class 0 OID 0)
-- Dependencies: 244
-- Name: students_student_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.students_student_id_seq OWNED BY public.students.student_id;


--
-- TOC entry 240 (class 1259 OID 19196)
-- Name: user_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_tbl (
    user_id integer NOT NULL,
    username character varying(50) NOT NULL,
    password_hash character varying(255) NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    role_id integer NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    date_created timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.user_tbl OWNER TO postgres;

--
-- TOC entry 239 (class 1259 OID 19195)
-- Name: user_tbl_user_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.user_tbl ALTER COLUMN user_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.user_tbl_user_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 226 (class 1259 OID 19090)
-- Name: verificationresult_tbl; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.verificationresult_tbl (
    verification_result_id integer NOT NULL,
    result_name character varying(30) NOT NULL
);


ALTER TABLE public.verificationresult_tbl OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 19089)
-- Name: verificationresult_tbl_verification_result_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.verificationresult_tbl ALTER COLUMN verification_result_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.verificationresult_tbl_verification_result_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 5050 (class 2604 OID 19446)
-- Name: students student_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.students ALTER COLUMN student_id SET DEFAULT nextval('public.students_student_id_seq'::regclass);


--
-- TOC entry 5272 (class 0 OID 19080)
-- Dependencies: 224
-- Data for Name: academicstatus_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.academicstatus_tbl (academic_status_id, status_name) FROM stdin;
1	Enrolled
2	On Leave
3	Dropped
4	Graduated
\.


--
-- TOC entry 5276 (class 0 OID 19100)
-- Dependencies: 228
-- Data for Name: authorizationstatus_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.authorizationstatus_tbl (authorization_status_id, status_name) FROM stdin;
1	Authorized
2	Denied
\.


--
-- TOC entry 5280 (class 0 OID 19120)
-- Dependencies: 232
-- Data for Name: camera_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.camera_tbl (camera_id, name, location, is_active) FROM stdin;
1	Camera 1	\N	t
\.


--
-- TOC entry 5284 (class 0 OID 19152)
-- Dependencies: 236
-- Data for Name: enrollment_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.enrollment_tbl (enrollment_id, student_id, enrollment_date, school_year, academic_status_id) FROM stdin;
\.


--
-- TOC entry 5290 (class 0 OID 19219)
-- Dependencies: 242
-- Data for Name: entry_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.entry_tbl (entry_id, student_id, entry_datetime, verification_result_id, authorization_status_id, user_id, camera_id, confidence, snapshot) FROM stdin;
\.


--
-- TOC entry 5286 (class 0 OID 19175)
-- Dependencies: 238
-- Data for Name: face_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.face_tbl (face_id, student_id, embedding, angle, photo, created_at) FROM stdin;
\.


--
-- TOC entry 5270 (class 0 OID 19067)
-- Dependencies: 222
-- Data for Name: program_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.program_tbl (program_id, program_code, program_name, program_years) FROM stdin;
1	BSEE	Bachelor of Science in Electrical Engineering	4
2	BSECE	Bachelor of Science in Electronics Engineering	4
3	BSIE	Bachelor of Science in Industrial Engineering	4
4	BSIT	Bachelor of Science in Information Technology	4
5	BSENT	Bachelor of Science in Entrepreneurship	4
6	BPAFA	Bachelor of Science in Public Administration with specialization in Fiscal Administration	4
7	BSPSY	Bachelor of Science in Psychology	4
8	BSEDEN	Bachelor of Secondary Education major in English	4
9	BTLED-ICT	Bachelor of Technology and Livelihood Education major in Information and Communication Technology	4
10	DIT	Diploma in Information Technology	2
11	DOMTLOM	Diploma in Office Management Technology with specialization in Legal Office Management	2
\.


--
-- TOC entry 5278 (class 0 OID 19110)
-- Dependencies: 230
-- Data for Name: role_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.role_tbl (role_id, role_name) FROM stdin;
1	Admin
2	Guard
\.


--
-- TOC entry 5282 (class 0 OID 19132)
-- Dependencies: 234
-- Data for Name: student_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.student_tbl (student_id, student_no, student_firstname, student_lastname, program_id, year_adjustment) FROM stdin;
\.


--
-- TOC entry 5292 (class 0 OID 19443)
-- Dependencies: 245
-- Data for Name: students; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.students (student_id, student_no, first_name, last_name, program, date_created) FROM stdin;
1	2026-00001	Juan	Dela Cruz	BSIT	2026-12-17 12:33:05.744985
2	2026-00002	Maria	Santos	BSEE	2026-12-17 12:33:05.744985
3	2026-00003	Ana	Reyes	BSIE	2026-12-17 12:33:15.804613
\.


--
-- TOC entry 5288 (class 0 OID 19196)
-- Dependencies: 240
-- Data for Name: user_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_tbl (user_id, username, password_hash, first_name, last_name, role_id, is_active, date_created) FROM stdin;
1	admin	$2a$10$fyD3.7lj2POogB8yJwzzn.MFVnAcGdII01Af.7OhU51BLVIyNLIqu	First	Admin	1	t	2026-12-17 00:44:57.196318+08
2	guard1	$2a$10$I8FXULVJiFLZtY6M0r5HTup6Q5BnWERPuF0dUbCGSN6Lj3YipH3VK	Test	Guard	2	t	2026-12-17 00:44:57.196318+08
3	Tester	$2y$10$Yg92SE.ox3T4TFyQFhGFn.DWBl5TxSWg6V3wgxg6KvMByEZcH7jce	Test	Test	2	t	2026-12-17 18:03:27.768795+08
4	Star	$2y$10$VpxhODjIOcHxCc.yN0/sm.pxkdI1Iklp2D7wmRCM9FpWs5ycERlXq	Jay Patrick	Amiler	2	t	2026-12-17 18:13:27.237389+08
\.


--
-- TOC entry 5274 (class 0 OID 19090)
-- Dependencies: 226
-- Data for Name: verificationresult_tbl; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.verificationresult_tbl (verification_result_id, result_name) FROM stdin;
1	Verified
2	Not Verified
\.


--
-- TOC entry 5413 (class 0 OID 0)
-- Dependencies: 223
-- Name: academicstatus_tbl_academic_status_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.academicstatus_tbl_academic_status_id_seq', 4, true);


--
-- TOC entry 5414 (class 0 OID 0)
-- Dependencies: 227
-- Name: authorizationstatus_tbl_authorization_status_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.authorizationstatus_tbl_authorization_status_id_seq', 2, true);


--
-- TOC entry 5415 (class 0 OID 0)
-- Dependencies: 231
-- Name: camera_tbl_camera_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.camera_tbl_camera_id_seq', 1, true);


--
-- TOC entry 5416 (class 0 OID 0)
-- Dependencies: 235
-- Name: enrollment_tbl_enrollment_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.enrollment_tbl_enrollment_id_seq', 1, false);


--
-- TOC entry 5417 (class 0 OID 0)
-- Dependencies: 241
-- Name: entry_tbl_entry_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.entry_tbl_entry_id_seq', 1, false);


--
-- TOC entry 5418 (class 0 OID 0)
-- Dependencies: 237
-- Name: face_tbl_face_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.face_tbl_face_id_seq', 1, false);


--
-- TOC entry 5419 (class 0 OID 0)
-- Dependencies: 221
-- Name: program_tbl_program_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.program_tbl_program_id_seq', 11, true);


--
-- TOC entry 5420 (class 0 OID 0)
-- Dependencies: 229
-- Name: role_tbl_role_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.role_tbl_role_id_seq', 2, true);


--
-- TOC entry 5421 (class 0 OID 0)
-- Dependencies: 233
-- Name: student_tbl_student_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.student_tbl_student_id_seq', 1, false);


--
-- TOC entry 5422 (class 0 OID 0)
-- Dependencies: 244
-- Name: students_student_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.students_student_id_seq', 33, true);


--
-- TOC entry 5423 (class 0 OID 0)
-- Dependencies: 239
-- Name: user_tbl_user_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_tbl_user_id_seq', 36, true);


--
-- TOC entry 5424 (class 0 OID 0)
-- Dependencies: 225
-- Name: verificationresult_tbl_verification_result_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.verificationresult_tbl_verification_result_id_seq', 2, true);


--
-- TOC entry 5060 (class 2606 OID 19086)
-- Name: academicstatus_tbl academicstatus_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.academicstatus_tbl
    ADD CONSTRAINT academicstatus_tbl_pkey PRIMARY KEY (academic_status_id);


--
-- TOC entry 5062 (class 2606 OID 19088)
-- Name: academicstatus_tbl academicstatus_tbl_status_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.academicstatus_tbl
    ADD CONSTRAINT academicstatus_tbl_status_name_key UNIQUE (status_name);


--
-- TOC entry 5068 (class 2606 OID 19106)
-- Name: authorizationstatus_tbl authorizationstatus_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.authorizationstatus_tbl
    ADD CONSTRAINT authorizationstatus_tbl_pkey PRIMARY KEY (authorization_status_id);


--
-- TOC entry 5070 (class 2606 OID 19108)
-- Name: authorizationstatus_tbl authorizationstatus_tbl_status_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.authorizationstatus_tbl
    ADD CONSTRAINT authorizationstatus_tbl_status_name_key UNIQUE (status_name);


--
-- TOC entry 5076 (class 2606 OID 19130)
-- Name: camera_tbl camera_tbl_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.camera_tbl
    ADD CONSTRAINT camera_tbl_name_key UNIQUE (name);


--
-- TOC entry 5078 (class 2606 OID 19128)
-- Name: camera_tbl camera_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.camera_tbl
    ADD CONSTRAINT camera_tbl_pkey PRIMARY KEY (camera_id);


--
-- TOC entry 5086 (class 2606 OID 19162)
-- Name: enrollment_tbl enrollment_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.enrollment_tbl
    ADD CONSTRAINT enrollment_tbl_pkey PRIMARY KEY (enrollment_id);


--
-- TOC entry 5096 (class 2606 OID 19227)
-- Name: entry_tbl entry_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entry_tbl
    ADD CONSTRAINT entry_tbl_pkey PRIMARY KEY (entry_id);


--
-- TOC entry 5089 (class 2606 OID 19188)
-- Name: face_tbl face_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.face_tbl
    ADD CONSTRAINT face_tbl_pkey PRIMARY KEY (face_id);


--
-- TOC entry 5056 (class 2606 OID 19076)
-- Name: program_tbl program_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.program_tbl
    ADD CONSTRAINT program_tbl_pkey PRIMARY KEY (program_id);


--
-- TOC entry 5058 (class 2606 OID 19078)
-- Name: program_tbl program_tbl_program_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.program_tbl
    ADD CONSTRAINT program_tbl_program_code_key UNIQUE (program_code);


--
-- TOC entry 5072 (class 2606 OID 19116)
-- Name: role_tbl role_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.role_tbl
    ADD CONSTRAINT role_tbl_pkey PRIMARY KEY (role_id);


--
-- TOC entry 5074 (class 2606 OID 19118)
-- Name: role_tbl role_tbl_role_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.role_tbl
    ADD CONSTRAINT role_tbl_role_name_key UNIQUE (role_name);


--
-- TOC entry 5082 (class 2606 OID 19143)
-- Name: student_tbl student_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.student_tbl
    ADD CONSTRAINT student_tbl_pkey PRIMARY KEY (student_id);


--
-- TOC entry 5084 (class 2606 OID 19145)
-- Name: student_tbl student_tbl_student_no_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.student_tbl
    ADD CONSTRAINT student_tbl_student_no_key UNIQUE (student_no);


--
-- TOC entry 5103 (class 2606 OID 19453)
-- Name: students students_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.students
    ADD CONSTRAINT students_pkey PRIMARY KEY (student_id);


--
-- TOC entry 5105 (class 2606 OID 19455)
-- Name: students students_student_no_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.students
    ADD CONSTRAINT students_student_no_key UNIQUE (student_no);


--
-- TOC entry 5092 (class 2606 OID 19210)
-- Name: user_tbl user_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_tbl
    ADD CONSTRAINT user_tbl_pkey PRIMARY KEY (user_id);


--
-- TOC entry 5094 (class 2606 OID 19212)
-- Name: user_tbl user_tbl_username_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_tbl
    ADD CONSTRAINT user_tbl_username_key UNIQUE (username);


--
-- TOC entry 5064 (class 2606 OID 19096)
-- Name: verificationresult_tbl verificationresult_tbl_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.verificationresult_tbl
    ADD CONSTRAINT verificationresult_tbl_pkey PRIMARY KEY (verification_result_id);


--
-- TOC entry 5066 (class 2606 OID 19098)
-- Name: verificationresult_tbl verificationresult_tbl_result_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.verificationresult_tbl
    ADD CONSTRAINT verificationresult_tbl_result_name_key UNIQUE (result_name);


--
-- TOC entry 5087 (class 1259 OID 19265)
-- Name: idx_enrollment_student_latest; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_enrollment_student_latest ON public.enrollment_tbl USING btree (student_id, enrollment_date DESC) INCLUDE (academic_status_id);


--
-- TOC entry 5097 (class 1259 OID 19263)
-- Name: idx_entry_cooldown_lookup; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_entry_cooldown_lookup ON public.entry_tbl USING btree (student_id, camera_id, entry_datetime DESC) WHERE (student_id IS NOT NULL);


--
-- TOC entry 5098 (class 1259 OID 19261)
-- Name: idx_entry_datetime_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_entry_datetime_id ON public.entry_tbl USING btree (entry_datetime DESC, entry_id DESC);


--
-- TOC entry 5099 (class 1259 OID 19264)
-- Name: idx_entry_report_covering; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_entry_report_covering ON public.entry_tbl USING btree (entry_datetime) INCLUDE (authorization_status_id);


--
-- TOC entry 5100 (class 1259 OID 19262)
-- Name: idx_entry_security_alerts; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_entry_security_alerts ON public.entry_tbl USING btree (entry_datetime DESC) WHERE ((authorization_status_id = 2) OR (verification_result_id = 2));


--
-- TOC entry 5101 (class 1259 OID 19254)
-- Name: idx_entry_student; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_entry_student ON public.entry_tbl USING btree (student_id);


--
-- TOC entry 5090 (class 1259 OID 19194)
-- Name: idx_face_student; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_face_student ON public.face_tbl USING btree (student_id);


--
-- TOC entry 5079 (class 1259 OID 19348)
-- Name: idx_student_fullname_trgm; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_student_fullname_trgm ON public.student_tbl USING gin (((((student_firstname)::text || ' '::text) || (student_lastname)::text)) public.gin_trgm_ops);


--
-- TOC entry 5080 (class 1259 OID 19266)
-- Name: idx_student_name_sort; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_student_name_sort ON public.student_tbl USING btree (student_lastname, student_firstname, student_id);


--
-- TOC entry 5119 (class 2620 OID 19386)
-- Name: entry_tbl entry_before_insert; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER entry_before_insert BEFORE INSERT ON public.entry_tbl FOR EACH ROW EXECUTE FUNCTION public.trg_entry_before_insert();


--
-- TOC entry 5120 (class 2620 OID 19388)
-- Name: entry_tbl entry_protect; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER entry_protect BEFORE DELETE OR UPDATE ON public.entry_tbl FOR EACH ROW EXECUTE FUNCTION public.trg_entry_protect();


--
-- TOC entry 5118 (class 2620 OID 19392)
-- Name: user_tbl keep_one_admin; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER keep_one_admin AFTER DELETE OR UPDATE OF is_active, role_id ON public.user_tbl FOR EACH STATEMENT EXECUTE FUNCTION public.trg_keep_one_admin();


--
-- TOC entry 5117 (class 2620 OID 19441)
-- Name: face_tbl prevent_duplicate_face_angle; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER prevent_duplicate_face_angle BEFORE INSERT OR UPDATE ON public.face_tbl FOR EACH ROW EXECUTE FUNCTION public.trg_prevent_duplicate_face_angle();


--
-- TOC entry 5116 (class 2620 OID 19390)
-- Name: student_tbl student_clean; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER student_clean BEFORE INSERT OR UPDATE ON public.student_tbl FOR EACH ROW EXECUTE FUNCTION public.trg_student_clean();


--
-- TOC entry 5107 (class 2606 OID 19168)
-- Name: enrollment_tbl enrollment_tbl_academic_status_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.enrollment_tbl
    ADD CONSTRAINT enrollment_tbl_academic_status_id_fkey FOREIGN KEY (academic_status_id) REFERENCES public.academicstatus_tbl(academic_status_id);


--
-- TOC entry 5108 (class 2606 OID 19163)
-- Name: enrollment_tbl enrollment_tbl_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.enrollment_tbl
    ADD CONSTRAINT enrollment_tbl_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.student_tbl(student_id) ON DELETE CASCADE;


--
-- TOC entry 5111 (class 2606 OID 19238)
-- Name: entry_tbl entry_tbl_authorization_status_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entry_tbl
    ADD CONSTRAINT entry_tbl_authorization_status_id_fkey FOREIGN KEY (authorization_status_id) REFERENCES public.authorizationstatus_tbl(authorization_status_id);


--
-- TOC entry 5112 (class 2606 OID 19248)
-- Name: entry_tbl entry_tbl_camera_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entry_tbl
    ADD CONSTRAINT entry_tbl_camera_id_fkey FOREIGN KEY (camera_id) REFERENCES public.camera_tbl(camera_id);


--
-- TOC entry 5113 (class 2606 OID 19228)
-- Name: entry_tbl entry_tbl_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entry_tbl
    ADD CONSTRAINT entry_tbl_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.student_tbl(student_id) ON DELETE SET NULL;


--
-- TOC entry 5114 (class 2606 OID 19243)
-- Name: entry_tbl entry_tbl_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entry_tbl
    ADD CONSTRAINT entry_tbl_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_tbl(user_id) ON DELETE SET NULL;


--
-- TOC entry 5115 (class 2606 OID 19233)
-- Name: entry_tbl entry_tbl_verification_result_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entry_tbl
    ADD CONSTRAINT entry_tbl_verification_result_id_fkey FOREIGN KEY (verification_result_id) REFERENCES public.verificationresult_tbl(verification_result_id);


--
-- TOC entry 5109 (class 2606 OID 19189)
-- Name: face_tbl face_tbl_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.face_tbl
    ADD CONSTRAINT face_tbl_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.student_tbl(student_id) ON DELETE CASCADE;


--
-- TOC entry 5106 (class 2606 OID 19146)
-- Name: student_tbl student_tbl_program_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.student_tbl
    ADD CONSTRAINT student_tbl_program_id_fkey FOREIGN KEY (program_id) REFERENCES public.program_tbl(program_id);


--
-- TOC entry 5110 (class 2606 OID 19213)
-- Name: user_tbl user_tbl_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_tbl
    ADD CONSTRAINT user_tbl_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.role_tbl(role_id);


--
-- TOC entry 5298 (class 0 OID 0)
-- Dependencies: 7
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: pg_database_owner
--

GRANT USAGE ON SCHEMA public TO app_login;
GRANT USAGE ON SCHEMA public TO app_guard;
GRANT USAGE ON SCHEMA public TO app_admin;
GRANT USAGE ON SCHEMA public TO school_app;


--
-- TOC entry 5301 (class 0 OID 0)
-- Dependencies: 313
-- Name: FUNCTION gtrgm_in(cstring); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_in(cstring) FROM PUBLIC;


--
-- TOC entry 5302 (class 0 OID 0)
-- Dependencies: 282
-- Name: FUNCTION gtrgm_out(public.gtrgm); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_out(public.gtrgm) FROM PUBLIC;


--
-- TOC entry 5303 (class 0 OID 0)
-- Dependencies: 303
-- Name: FUNCTION armor(bytea); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.armor(bytea) FROM PUBLIC;


--
-- TOC entry 5304 (class 0 OID 0)
-- Dependencies: 311
-- Name: FUNCTION armor(bytea, text[], text[]); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.armor(bytea, text[], text[]) FROM PUBLIC;


--
-- TOC entry 5305 (class 0 OID 0)
-- Dependencies: 360
-- Name: FUNCTION crypt(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.crypt(text, text) FROM PUBLIC;


--
-- TOC entry 5306 (class 0 OID 0)
-- Dependencies: 257
-- Name: FUNCTION dearmor(text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.dearmor(text) FROM PUBLIC;


--
-- TOC entry 5307 (class 0 OID 0)
-- Dependencies: 328
-- Name: FUNCTION decrypt(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.decrypt(bytea, bytea, text) FROM PUBLIC;


--
-- TOC entry 5308 (class 0 OID 0)
-- Dependencies: 297
-- Name: FUNCTION decrypt_iv(bytea, bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.decrypt_iv(bytea, bytea, bytea, text) FROM PUBLIC;


--
-- TOC entry 5309 (class 0 OID 0)
-- Dependencies: 276
-- Name: FUNCTION digest(bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.digest(bytea, text) FROM PUBLIC;


--
-- TOC entry 5310 (class 0 OID 0)
-- Dependencies: 330
-- Name: FUNCTION digest(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.digest(text, text) FROM PUBLIC;


--
-- TOC entry 5311 (class 0 OID 0)
-- Dependencies: 292
-- Name: FUNCTION encrypt(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.encrypt(bytea, bytea, text) FROM PUBLIC;


--
-- TOC entry 5312 (class 0 OID 0)
-- Dependencies: 268
-- Name: FUNCTION encrypt_iv(bytea, bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.encrypt_iv(bytea, bytea, bytea, text) FROM PUBLIC;


--
-- TOC entry 5313 (class 0 OID 0)
-- Dependencies: 277
-- Name: FUNCTION f_camera_id(p_camera character varying); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.f_camera_id(p_camera character varying) FROM PUBLIC;


--
-- TOC entry 5314 (class 0 OID 0)
-- Dependencies: 333
-- Name: FUNCTION f_program_id(p_name character varying); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.f_program_id(p_name character varying) FROM PUBLIC;


--
-- TOC entry 5315 (class 0 OID 0)
-- Dependencies: 335
-- Name: FUNCTION f_role_id(p_name character varying); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.f_role_id(p_name character varying) FROM PUBLIC;


--
-- TOC entry 5316 (class 0 OID 0)
-- Dependencies: 265
-- Name: FUNCTION f_status_id(p_name character varying); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.f_status_id(p_name character varying) FROM PUBLIC;


--
-- TOC entry 5317 (class 0 OID 0)
-- Dependencies: 319
-- Name: FUNCTION fips_mode(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.fips_mode() FROM PUBLIC;


--
-- TOC entry 5318 (class 0 OID 0)
-- Dependencies: 339
-- Name: FUNCTION gen_random_bytes(integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gen_random_bytes(integer) FROM PUBLIC;


--
-- TOC entry 5319 (class 0 OID 0)
-- Dependencies: 273
-- Name: FUNCTION gen_random_uuid(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gen_random_uuid() FROM PUBLIC;


--
-- TOC entry 5320 (class 0 OID 0)
-- Dependencies: 269
-- Name: FUNCTION gen_salt(text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gen_salt(text) FROM PUBLIC;


--
-- TOC entry 5321 (class 0 OID 0)
-- Dependencies: 299
-- Name: FUNCTION gen_salt(text, integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gen_salt(text, integer) FROM PUBLIC;


--
-- TOC entry 5322 (class 0 OID 0)
-- Dependencies: 314
-- Name: FUNCTION get_cameras(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_cameras() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_cameras() TO app_guard;


--
-- TOC entry 5323 (class 0 OID 0)
-- Dependencies: 249
-- Name: FUNCTION get_entry_history(p_limit integer, p_before_time timestamp with time zone, p_before_id bigint); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_entry_history(p_limit integer, p_before_time timestamp with time zone, p_before_id bigint) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_entry_history(p_limit integer, p_before_time timestamp with time zone, p_before_id bigint) TO app_guard;


--
-- TOC entry 5324 (class 0 OID 0)
-- Dependencies: 353
-- Name: FUNCTION get_face_encodings(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_face_encodings() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_face_encodings() TO app_guard;


--
-- TOC entry 5325 (class 0 OID 0)
-- Dependencies: 350
-- Name: FUNCTION get_front_photo(p_student_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_front_photo(p_student_id integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_front_photo(p_student_id integer) TO app_guard;


--
-- TOC entry 5326 (class 0 OID 0)
-- Dependencies: 336
-- Name: FUNCTION get_login(p_username character varying); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_login(p_username character varying) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_login(p_username character varying) TO app_login;


--
-- TOC entry 5327 (class 0 OID 0)
-- Dependencies: 322
-- Name: FUNCTION get_programs(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_programs() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_programs() TO app_guard;


--
-- TOC entry 5328 (class 0 OID 0)
-- Dependencies: 284
-- Name: FUNCTION get_student(p_student_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_student(p_student_id integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_student(p_student_id integer) TO app_guard;


--
-- TOC entry 5329 (class 0 OID 0)
-- Dependencies: 365
-- Name: FUNCTION get_student_by_no(p_student_no character varying); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_student_by_no(p_student_no character varying) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_student_by_no(p_student_no character varying) TO app_guard;


--
-- TOC entry 5330 (class 0 OID 0)
-- Dependencies: 251
-- Name: FUNCTION get_unknown_snapshot(p_entry_id bigint); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_unknown_snapshot(p_entry_id bigint) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_unknown_snapshot(p_entry_id bigint) TO app_guard;


--
-- TOC entry 5331 (class 0 OID 0)
-- Dependencies: 338
-- Name: FUNCTION get_users(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_users() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_users() TO app_admin;


--
-- TOC entry 5332 (class 0 OID 0)
-- Dependencies: 250
-- Name: FUNCTION gin_extract_query_trgm(text, internal, smallint, internal, internal, internal, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gin_extract_query_trgm(text, internal, smallint, internal, internal, internal, internal) FROM PUBLIC;


--
-- TOC entry 5333 (class 0 OID 0)
-- Dependencies: 325
-- Name: FUNCTION gin_extract_value_trgm(text, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gin_extract_value_trgm(text, internal) FROM PUBLIC;


--
-- TOC entry 5334 (class 0 OID 0)
-- Dependencies: 340
-- Name: FUNCTION gin_trgm_consistent(internal, smallint, text, integer, internal, internal, internal, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gin_trgm_consistent(internal, smallint, text, integer, internal, internal, internal, internal) FROM PUBLIC;


--
-- TOC entry 5335 (class 0 OID 0)
-- Dependencies: 281
-- Name: FUNCTION gin_trgm_triconsistent(internal, smallint, text, integer, internal, internal, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gin_trgm_triconsistent(internal, smallint, text, integer, internal, internal, internal) FROM PUBLIC;


--
-- TOC entry 5336 (class 0 OID 0)
-- Dependencies: 347
-- Name: FUNCTION gtrgm_compress(internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_compress(internal) FROM PUBLIC;


--
-- TOC entry 5337 (class 0 OID 0)
-- Dependencies: 305
-- Name: FUNCTION gtrgm_consistent(internal, text, smallint, oid, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_consistent(internal, text, smallint, oid, internal) FROM PUBLIC;


--
-- TOC entry 5338 (class 0 OID 0)
-- Dependencies: 332
-- Name: FUNCTION gtrgm_decompress(internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_decompress(internal) FROM PUBLIC;


--
-- TOC entry 5339 (class 0 OID 0)
-- Dependencies: 337
-- Name: FUNCTION gtrgm_distance(internal, text, smallint, oid, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_distance(internal, text, smallint, oid, internal) FROM PUBLIC;


--
-- TOC entry 5340 (class 0 OID 0)
-- Dependencies: 264
-- Name: FUNCTION gtrgm_options(internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_options(internal) FROM PUBLIC;


--
-- TOC entry 5341 (class 0 OID 0)
-- Dependencies: 263
-- Name: FUNCTION gtrgm_penalty(internal, internal, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_penalty(internal, internal, internal) FROM PUBLIC;


--
-- TOC entry 5342 (class 0 OID 0)
-- Dependencies: 286
-- Name: FUNCTION gtrgm_picksplit(internal, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_picksplit(internal, internal) FROM PUBLIC;


--
-- TOC entry 5343 (class 0 OID 0)
-- Dependencies: 255
-- Name: FUNCTION gtrgm_same(public.gtrgm, public.gtrgm, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_same(public.gtrgm, public.gtrgm, internal) FROM PUBLIC;


--
-- TOC entry 5344 (class 0 OID 0)
-- Dependencies: 288
-- Name: FUNCTION gtrgm_union(internal, internal); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.gtrgm_union(internal, internal) FROM PUBLIC;


--
-- TOC entry 5345 (class 0 OID 0)
-- Dependencies: 316
-- Name: FUNCTION hmac(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.hmac(bytea, bytea, text) FROM PUBLIC;


--
-- TOC entry 5346 (class 0 OID 0)
-- Dependencies: 279
-- Name: FUNCTION hmac(text, text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.hmac(text, text, text) FROM PUBLIC;


--
-- TOC entry 5347 (class 0 OID 0)
-- Dependencies: 294
-- Name: FUNCTION is_student_allowed(p_student_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.is_student_allowed(p_student_id integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_student_allowed(p_student_id integer) TO app_guard;


--
-- TOC entry 5348 (class 0 OID 0)
-- Dependencies: 258
-- Name: FUNCTION pgp_armor_headers(text, OUT key text, OUT value text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_armor_headers(text, OUT key text, OUT value text) FROM PUBLIC;


--
-- TOC entry 5349 (class 0 OID 0)
-- Dependencies: 326
-- Name: FUNCTION pgp_key_id(bytea); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_key_id(bytea) FROM PUBLIC;


--
-- TOC entry 5350 (class 0 OID 0)
-- Dependencies: 272
-- Name: FUNCTION pgp_pub_decrypt(bytea, bytea); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_decrypt(bytea, bytea) FROM PUBLIC;


--
-- TOC entry 5351 (class 0 OID 0)
-- Dependencies: 361
-- Name: FUNCTION pgp_pub_decrypt(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_decrypt(bytea, bytea, text) FROM PUBLIC;


--
-- TOC entry 5352 (class 0 OID 0)
-- Dependencies: 320
-- Name: FUNCTION pgp_pub_decrypt(bytea, bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_decrypt(bytea, bytea, text, text) FROM PUBLIC;


--
-- TOC entry 5353 (class 0 OID 0)
-- Dependencies: 287
-- Name: FUNCTION pgp_pub_decrypt_bytea(bytea, bytea); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_decrypt_bytea(bytea, bytea) FROM PUBLIC;


--
-- TOC entry 5354 (class 0 OID 0)
-- Dependencies: 302
-- Name: FUNCTION pgp_pub_decrypt_bytea(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_decrypt_bytea(bytea, bytea, text) FROM PUBLIC;


--
-- TOC entry 5355 (class 0 OID 0)
-- Dependencies: 327
-- Name: FUNCTION pgp_pub_decrypt_bytea(bytea, bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_decrypt_bytea(bytea, bytea, text, text) FROM PUBLIC;


--
-- TOC entry 5356 (class 0 OID 0)
-- Dependencies: 246
-- Name: FUNCTION pgp_pub_encrypt(text, bytea); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_encrypt(text, bytea) FROM PUBLIC;


--
-- TOC entry 5357 (class 0 OID 0)
-- Dependencies: 262
-- Name: FUNCTION pgp_pub_encrypt(text, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_encrypt(text, bytea, text) FROM PUBLIC;


--
-- TOC entry 5358 (class 0 OID 0)
-- Dependencies: 346
-- Name: FUNCTION pgp_pub_encrypt_bytea(bytea, bytea); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_encrypt_bytea(bytea, bytea) FROM PUBLIC;


--
-- TOC entry 5359 (class 0 OID 0)
-- Dependencies: 267
-- Name: FUNCTION pgp_pub_encrypt_bytea(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_pub_encrypt_bytea(bytea, bytea, text) FROM PUBLIC;


--
-- TOC entry 5360 (class 0 OID 0)
-- Dependencies: 285
-- Name: FUNCTION pgp_sym_decrypt(bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_sym_decrypt(bytea, text) FROM PUBLIC;


--
-- TOC entry 5361 (class 0 OID 0)
-- Dependencies: 289
-- Name: FUNCTION pgp_sym_decrypt(bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_sym_decrypt(bytea, text, text) FROM PUBLIC;


--
-- TOC entry 5362 (class 0 OID 0)
-- Dependencies: 349
-- Name: FUNCTION pgp_sym_decrypt_bytea(bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_sym_decrypt_bytea(bytea, text) FROM PUBLIC;


--
-- TOC entry 5363 (class 0 OID 0)
-- Dependencies: 345
-- Name: FUNCTION pgp_sym_decrypt_bytea(bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_sym_decrypt_bytea(bytea, text, text) FROM PUBLIC;


--
-- TOC entry 5364 (class 0 OID 0)
-- Dependencies: 293
-- Name: FUNCTION pgp_sym_encrypt(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_sym_encrypt(text, text) FROM PUBLIC;


--
-- TOC entry 5365 (class 0 OID 0)
-- Dependencies: 290
-- Name: FUNCTION pgp_sym_encrypt(text, text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_sym_encrypt(text, text, text) FROM PUBLIC;


--
-- TOC entry 5366 (class 0 OID 0)
-- Dependencies: 247
-- Name: FUNCTION pgp_sym_encrypt_bytea(bytea, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_sym_encrypt_bytea(bytea, text) FROM PUBLIC;


--
-- TOC entry 5367 (class 0 OID 0)
-- Dependencies: 357
-- Name: FUNCTION pgp_sym_encrypt_bytea(bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.pgp_sym_encrypt_bytea(bytea, text, text) FROM PUBLIC;


--
-- TOC entry 5368 (class 0 OID 0)
-- Dependencies: 298
-- Name: FUNCTION report_by_program(p_from date, p_to date); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.report_by_program(p_from date, p_to date) FROM PUBLIC;
GRANT ALL ON FUNCTION public.report_by_program(p_from date, p_to date) TO app_admin;


--
-- TOC entry 5369 (class 0 OID 0)
-- Dependencies: 259
-- Name: FUNCTION report_daily(p_from date, p_to date); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.report_daily(p_from date, p_to date) FROM PUBLIC;
GRANT ALL ON FUNCTION public.report_daily(p_from date, p_to date) TO app_admin;


--
-- TOC entry 5370 (class 0 OID 0)
-- Dependencies: 308
-- Name: FUNCTION report_peak_hours(p_from date, p_to date); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.report_peak_hours(p_from date, p_to date) FROM PUBLIC;
GRANT ALL ON FUNCTION public.report_peak_hours(p_from date, p_to date) TO app_admin;


--
-- TOC entry 5371 (class 0 OID 0)
-- Dependencies: 329
-- Name: FUNCTION search_entries(p_from date, p_to date, p_authorization character varying, p_verification character varying, p_program character varying, p_limit integer, p_offset integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.search_entries(p_from date, p_to date, p_authorization character varying, p_verification character varying, p_program character varying, p_limit integer, p_offset integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.search_entries(p_from date, p_to date, p_authorization character varying, p_verification character varying, p_program character varying, p_limit integer, p_offset integer) TO app_guard;


--
-- TOC entry 5372 (class 0 OID 0)
-- Dependencies: 283
-- Name: FUNCTION search_students(p_search text, p_program character varying, p_year_level integer, p_status character varying, p_limit integer, p_offset integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.search_students(p_search text, p_program character varying, p_year_level integer, p_status character varying, p_limit integer, p_offset integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.search_students(p_search text, p_program character varying, p_year_level integer, p_status character varying, p_limit integer, p_offset integer) TO app_guard;


--
-- TOC entry 5373 (class 0 OID 0)
-- Dependencies: 296
-- Name: FUNCTION set_limit(real); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.set_limit(real) FROM PUBLIC;


--
-- TOC entry 5374 (class 0 OID 0)
-- Dependencies: 274
-- Name: FUNCTION show_limit(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.show_limit() FROM PUBLIC;


--
-- TOC entry 5375 (class 0 OID 0)
-- Dependencies: 324
-- Name: FUNCTION show_trgm(text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.show_trgm(text) FROM PUBLIC;


--
-- TOC entry 5376 (class 0 OID 0)
-- Dependencies: 355
-- Name: FUNCTION similarity(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.similarity(text, text) FROM PUBLIC;


--
-- TOC entry 5377 (class 0 OID 0)
-- Dependencies: 312
-- Name: FUNCTION similarity_dist(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.similarity_dist(text, text) FROM PUBLIC;


--
-- TOC entry 5378 (class 0 OID 0)
-- Dependencies: 256
-- Name: FUNCTION similarity_op(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.similarity_op(text, text) FROM PUBLIC;


--
-- TOC entry 5379 (class 0 OID 0)
-- Dependencies: 334
-- Name: PROCEDURE sp_add_enrollment(IN p_student_id integer, IN p_enrollment_date date, IN p_status character varying, INOUT p_enrollment_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_add_enrollment(IN p_student_id integer, IN p_enrollment_date date, IN p_status character varying, INOUT p_enrollment_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_add_enrollment(IN p_student_id integer, IN p_enrollment_date date, IN p_status character varying, INOUT p_enrollment_id integer) TO app_admin;


--
-- TOC entry 5380 (class 0 OID 0)
-- Dependencies: 248
-- Name: PROCEDURE sp_add_face(IN p_student_id integer, IN p_embedding double precision[], IN p_angle character varying, IN p_photo character varying, INOUT p_face_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_add_face(IN p_student_id integer, IN p_embedding double precision[], IN p_angle character varying, IN p_photo character varying, INOUT p_face_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_add_face(IN p_student_id integer, IN p_embedding double precision[], IN p_angle character varying, IN p_photo character varying, INOUT p_face_id integer) TO app_admin;


--
-- TOC entry 5381 (class 0 OID 0)
-- Dependencies: 301
-- Name: PROCEDURE sp_add_program(IN p_code character varying, IN p_name character varying, IN p_years smallint, INOUT p_program_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_add_program(IN p_code character varying, IN p_name character varying, IN p_years smallint, INOUT p_program_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_add_program(IN p_code character varying, IN p_name character varying, IN p_years smallint, INOUT p_program_id integer) TO app_admin;


--
-- TOC entry 5382 (class 0 OID 0)
-- Dependencies: 300
-- Name: PROCEDURE sp_add_user(IN p_username character varying, IN p_password_hash character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_role character varying, INOUT p_user_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_add_user(IN p_username character varying, IN p_password_hash character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_role character varying, INOUT p_user_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_add_user(IN p_username character varying, IN p_password_hash character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_role character varying, INOUT p_user_id integer) TO app_admin;


--
-- TOC entry 5383 (class 0 OID 0)
-- Dependencies: 348
-- Name: PROCEDURE sp_delete_enrollment(IN p_enrollment_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_delete_enrollment(IN p_enrollment_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_delete_enrollment(IN p_enrollment_id integer) TO app_admin;


--
-- TOC entry 5384 (class 0 OID 0)
-- Dependencies: 295
-- Name: PROCEDURE sp_delete_face(IN p_face_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_delete_face(IN p_face_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_delete_face(IN p_face_id integer) TO app_admin;


--
-- TOC entry 5385 (class 0 OID 0)
-- Dependencies: 275
-- Name: PROCEDURE sp_delete_program(IN p_program_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_delete_program(IN p_program_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_delete_program(IN p_program_id integer) TO app_admin;


--
-- TOC entry 5386 (class 0 OID 0)
-- Dependencies: 364
-- Name: PROCEDURE sp_delete_student(IN p_student_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_delete_student(IN p_student_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_delete_student(IN p_student_id integer) TO app_admin;


--
-- TOC entry 5387 (class 0 OID 0)
-- Dependencies: 342
-- Name: PROCEDURE sp_delete_user(IN p_user_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_delete_user(IN p_user_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_delete_user(IN p_user_id integer) TO app_admin;


--
-- TOC entry 5388 (class 0 OID 0)
-- Dependencies: 323
-- Name: PROCEDURE sp_log_entry(IN p_student_id integer, IN p_confidence real, IN p_snapshot character varying, IN p_camera character varying, IN p_user_id integer, INOUT p_entry_id bigint, INOUT p_authorization character varying); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_log_entry(IN p_student_id integer, IN p_confidence real, IN p_snapshot character varying, IN p_camera character varying, IN p_user_id integer, INOUT p_entry_id bigint, INOUT p_authorization character varying) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_log_entry(IN p_student_id integer, IN p_confidence real, IN p_snapshot character varying, IN p_camera character varying, IN p_user_id integer, INOUT p_entry_id bigint, INOUT p_authorization character varying) TO app_guard;


--
-- TOC entry 5389 (class 0 OID 0)
-- Dependencies: 344
-- Name: PROCEDURE sp_register_student(IN p_student_no character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_program_code character varying, IN p_enrollment_date date, INOUT p_student_id integer); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_register_student(IN p_student_no character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_program_code character varying, IN p_enrollment_date date, INOUT p_student_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_register_student(IN p_student_no character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_program_code character varying, IN p_enrollment_date date, INOUT p_student_id integer) TO app_admin;


--
-- TOC entry 5390 (class 0 OID 0)
-- Dependencies: 358
-- Name: PROCEDURE sp_update_enrollment(IN p_enrollment_id integer, IN p_status character varying); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_update_enrollment(IN p_enrollment_id integer, IN p_status character varying) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_update_enrollment(IN p_enrollment_id integer, IN p_status character varying) TO app_admin;


--
-- TOC entry 5391 (class 0 OID 0)
-- Dependencies: 270
-- Name: PROCEDURE sp_update_face(IN p_face_id integer, IN p_embedding double precision[], IN p_angle character varying, IN p_photo character varying); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_update_face(IN p_face_id integer, IN p_embedding double precision[], IN p_angle character varying, IN p_photo character varying) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_update_face(IN p_face_id integer, IN p_embedding double precision[], IN p_angle character varying, IN p_photo character varying) TO app_admin;


--
-- TOC entry 5392 (class 0 OID 0)
-- Dependencies: 341
-- Name: PROCEDURE sp_update_program(IN p_program_id integer, IN p_name character varying, IN p_years smallint); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_update_program(IN p_program_id integer, IN p_name character varying, IN p_years smallint) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_update_program(IN p_program_id integer, IN p_name character varying, IN p_years smallint) TO app_admin;


--
-- TOC entry 5393 (class 0 OID 0)
-- Dependencies: 317
-- Name: PROCEDURE sp_update_student(IN p_student_id integer, IN p_student_no character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_program_code character varying, IN p_year_adjustment smallint); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_update_student(IN p_student_id integer, IN p_student_no character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_program_code character varying, IN p_year_adjustment smallint) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_update_student(IN p_student_id integer, IN p_student_no character varying, IN p_firstname character varying, IN p_lastname character varying, IN p_program_code character varying, IN p_year_adjustment smallint) TO app_admin;


--
-- TOC entry 5394 (class 0 OID 0)
-- Dependencies: 278
-- Name: PROCEDURE sp_update_user(IN p_user_id integer, IN p_firstname character varying, IN p_lastname character varying, IN p_role character varying, IN p_password_hash character varying, IN p_is_active boolean); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON PROCEDURE public.sp_update_user(IN p_user_id integer, IN p_firstname character varying, IN p_lastname character varying, IN p_role character varying, IN p_password_hash character varying, IN p_is_active boolean) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_update_user(IN p_user_id integer, IN p_firstname character varying, IN p_lastname character varying, IN p_role character varying, IN p_password_hash character varying, IN p_is_active boolean) TO app_admin;


--
-- TOC entry 5395 (class 0 OID 0)
-- Dependencies: 271
-- Name: FUNCTION strict_word_similarity(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.strict_word_similarity(text, text) FROM PUBLIC;


--
-- TOC entry 5396 (class 0 OID 0)
-- Dependencies: 280
-- Name: FUNCTION strict_word_similarity_commutator_op(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.strict_word_similarity_commutator_op(text, text) FROM PUBLIC;


--
-- TOC entry 5397 (class 0 OID 0)
-- Dependencies: 309
-- Name: FUNCTION strict_word_similarity_dist_commutator_op(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.strict_word_similarity_dist_commutator_op(text, text) FROM PUBLIC;


--
-- TOC entry 5398 (class 0 OID 0)
-- Dependencies: 261
-- Name: FUNCTION strict_word_similarity_dist_op(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.strict_word_similarity_dist_op(text, text) FROM PUBLIC;


--
-- TOC entry 5399 (class 0 OID 0)
-- Dependencies: 315
-- Name: FUNCTION strict_word_similarity_op(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.strict_word_similarity_op(text, text) FROM PUBLIC;


--
-- TOC entry 5400 (class 0 OID 0)
-- Dependencies: 359
-- Name: FUNCTION trg_entry_before_insert(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.trg_entry_before_insert() FROM PUBLIC;


--
-- TOC entry 5401 (class 0 OID 0)
-- Dependencies: 260
-- Name: FUNCTION trg_entry_protect(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.trg_entry_protect() FROM PUBLIC;


--
-- TOC entry 5402 (class 0 OID 0)
-- Dependencies: 254
-- Name: FUNCTION trg_keep_one_admin(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.trg_keep_one_admin() FROM PUBLIC;


--
-- TOC entry 5403 (class 0 OID 0)
-- Dependencies: 310
-- Name: FUNCTION trg_prevent_duplicate_face_angle(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.trg_prevent_duplicate_face_angle() FROM PUBLIC;


--
-- TOC entry 5404 (class 0 OID 0)
-- Dependencies: 352
-- Name: FUNCTION trg_student_clean(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.trg_student_clean() FROM PUBLIC;


--
-- TOC entry 5405 (class 0 OID 0)
-- Dependencies: 306
-- Name: FUNCTION word_similarity(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.word_similarity(text, text) FROM PUBLIC;


--
-- TOC entry 5406 (class 0 OID 0)
-- Dependencies: 304
-- Name: FUNCTION word_similarity_commutator_op(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.word_similarity_commutator_op(text, text) FROM PUBLIC;


--
-- TOC entry 5407 (class 0 OID 0)
-- Dependencies: 266
-- Name: FUNCTION word_similarity_dist_commutator_op(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.word_similarity_dist_commutator_op(text, text) FROM PUBLIC;


--
-- TOC entry 5408 (class 0 OID 0)
-- Dependencies: 331
-- Name: FUNCTION word_similarity_dist_op(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.word_similarity_dist_op(text, text) FROM PUBLIC;


--
-- TOC entry 5409 (class 0 OID 0)
-- Dependencies: 318
-- Name: FUNCTION word_similarity_op(text, text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.word_similarity_op(text, text) FROM PUBLIC;


--
-- TOC entry 5410 (class 0 OID 0)
-- Dependencies: 245
-- Name: TABLE students; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.students TO school_app;


--
-- TOC entry 5412 (class 0 OID 0)
-- Dependencies: 244
-- Name: SEQUENCE students_student_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.students_student_id_seq TO school_app;


--
-- TOC entry 2238 (class 826 OID 19398)
-- Name: DEFAULT PRIVILEGES FOR FUNCTIONS; Type: DEFAULT ACL; Schema: -; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres REVOKE ALL ON FUNCTIONS FROM PUBLIC;


-- Completed on 2026-12-18 23:26:23

--
-- PostgreSQL database dump complete
--

\unrestrict 8QImqL8ouHLkGo991khJ4EBEXihtgyrLUSOzJAt71JBgBaSfokORgdtgoCnhLr7


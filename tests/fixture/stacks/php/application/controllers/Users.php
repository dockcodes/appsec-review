<?php
defined('BASEPATH') OR exit('No direct script access allowed');

class Users extends CI_Controller
{
    public function search()
    {
        $name = $this->input->post('name', TRUE);
        $raw = $this->input->post('name');
        $q = $this->db->query("SELECT * FROM users WHERE name = '$name'");
        $ok = $this->db->query('SELECT * FROM users WHERE name = ?', array($name));
        $this->db->where("status = '" . $this->input->get('status') . "'");
        $this->db->where('status', $this->input->get('status'));
        return array($q, $ok, $raw);
    }
}
